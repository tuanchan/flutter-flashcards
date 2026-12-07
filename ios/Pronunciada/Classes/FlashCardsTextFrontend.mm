#import "FlashCardsTextFrontend.h"
#include <Python/Python.h>
#include <vector>
#include <string>
#include <openjtalk/mecab.h>
#include <openjtalk/njd.h>
#include <openjtalk/jpcommon.h>
#include <openjtalk/text2mecab.h>
#include <openjtalk/mecab2njd.h>
#include <openjtalk/njd2jpcommon.h>
#include <openjtalk/njd_set_pronunciation.h>
#include <openjtalk/njd_set_digit.h>
#include <openjtalk/njd_set_accent_phrase.h>
#include <openjtalk/njd_set_accent_type.h>
#include <openjtalk/njd_set_unvoiced_vowel.h>
#include <openjtalk/njd_set_long_vowel.h>
#undef BOOL

namespace {
Mecab mecab;
NJD njd;
JPCommon common;
bool jtReady = false;
std::string dictionary;
PyObject *lastLabels = nullptr;
PyObject *targetFunction = nullptr;
bool pythonReady = false;
bool pythonAttempted = false;

PyObject *runFrontend(PyObject *, PyObject *args, PyObject *) {
  const char *text = nullptr;
  if (!PyArg_ParseTuple(args, "s", &text)) return nullptr;
  if (!jtReady) {
    Mecab_initialize(&mecab); NJD_initialize(&njd); JPCommon_initialize(&common);
    if (!Mecab_load(&mecab, dictionary.c_str())) {
      PyErr_SetString(PyExc_RuntimeError, "Offline Japanese dictionary could not load");
      return nullptr;
    }
    jtReady = true;
  }
  Mecab_refresh(&mecab); NJD_refresh(&njd); JPCommon_refresh(&common);
  std::vector<char> normalized(65536);
  if (text2mecab(normalized.data(), normalized.size(), text) != TEXT2MECAB_RESULT_SUCCESS ||
      !Mecab_analysis(&mecab, normalized.data())) {
    PyErr_SetString(PyExc_ValueError, "Japanese reference could not be analyzed");
    return nullptr;
  }
  mecab2njd(&njd, Mecab_get_feature(&mecab), Mecab_get_size(&mecab));
  njd_set_pronunciation(&njd); njd_set_digit(&njd);
  njd_set_accent_phrase(&njd); njd_set_accent_type(&njd);
  njd_set_unvoiced_vowel(&njd); njd_set_long_vowel(&njd);
  PyObject *words = PyList_New(0);
  for (NJDNode *node = njd.head; node; node = node->next) {
    const char *surface = NJDNode_get_string(node);
    const char *pron = NJDNode_get_pron(node);
    const char *read = NJDNode_get_read(node);
    const char *pos = NJDNode_get_pos(node);
    PyObject *word = Py_BuildValue("{s:s,s:s,s:i,s:s,s:s}", "string", surface ? surface : "",
                                  "pron", pron ? pron : "", "mora_size", NJDNode_get_mora_size(node),
                                  "read", read ? read : "", "pos", pos ? pos : "");
    if (!word || PyList_Append(words, word) < 0) {
      Py_XDECREF(word); Py_DECREF(words); return nullptr;
    }
    Py_DECREF(word);
  }
  njd2jpcommon(&common, &njd); JPCommon_make_label(&common);
  Py_XDECREF(lastLabels); lastLabels = PyList_New(0);
  const int count = JPCommon_get_label_size(&common);
  char **labels = JPCommon_get_label_feature(&common);
  for (int i = 0; i < count; ++i) {
    PyObject *label = PyUnicode_FromString(labels[i]);
    if (!label || PyList_Append(lastLabels, label) < 0) {
      Py_XDECREF(label); Py_DECREF(words); return nullptr;
    }
    Py_DECREF(label);
  }
  return words;
}
PyObject *makeLabels(PyObject *, PyObject *) {
  if (!lastLabels) return PyList_New(0);
  Py_INCREF(lastLabels); return lastLabels;
}
PyMethodDef jtMethods[] = {
  {"run_frontend", reinterpret_cast<PyCFunction>(runFrontend), METH_VARARGS | METH_KEYWORDS, nullptr},
  {"make_label", makeLabels, METH_VARARGS, nullptr},
  {nullptr, nullptr, 0, nullptr}
};
PyModuleDef jtModule = {PyModuleDef_HEAD_INIT, "pyopenjtalk", nullptr, -1, jtMethods};
PyObject *createJtalk() { return PyModule_Create(&jtModule); }

bool initializePython() {
  if (pythonReady) return true;
  if (pythonAttempted) return false;
  pythonAttempted = true;
  NSString *root = NSBundle.mainBundle.bundlePath;
  dictionary = [[root stringByAppendingPathComponent:@"openjtalk-dictionary"] UTF8String];
  if (PyImport_AppendInittab("pyopenjtalk", createJtalk) != 0) return false;
  PyPreConfig pre; PyPreConfig_InitIsolatedConfig(&pre); pre.utf8_mode = 1;
  PyStatus status = Py_PreInitialize(&pre);
  if (PyStatus_Exception(status)) return false;
  PyConfig config; PyConfig_InitIsolatedConfig(&config);
  config.write_bytecode = 0; config.install_signal_handlers = 0;
  config.buffered_stdio = 0; config.site_import = 0; config.module_search_paths_set = 1;
  NSString *home = [root stringByAppendingPathComponent:@"python"];
  // Apple's .fwork loader resolves extension frameworks relative to
  // dirname(sys.executable). An embedded interpreter must name Runner here;
  // otherwise even stdlib modules such as unicodedata/array may not load.
  NSString *executable = NSBundle.mainBundle.executablePath;
  status = PyConfig_SetBytesString(&config, &config.executable, executable.UTF8String);
  if (!PyStatus_Exception(status)) {
    status = PyConfig_SetBytesString(&config, &config.home, home.UTF8String);
  }
  if (!PyStatus_Exception(status)) {
    for (NSString *suffix in @[@"python/lib/python3.13", @"python/lib/python3.13/lib-dynload", @"g2p"]) {
      wchar_t *path = Py_DecodeLocale([[root stringByAppendingPathComponent:suffix] UTF8String], nullptr);
      if (!path) { PyConfig_Clear(&config); return false; }
      status = PyWideStringList_Append(&config.module_search_paths, path);
      PyMem_RawFree(path);
      if (PyStatus_Exception(status)) break;
    }
  }
  if (!PyStatus_Exception(status)) status = Py_InitializeFromConfig(&config);
  PyConfig_Clear(&config);
  if (PyStatus_Exception(status)) return false;
  PyObject *module = PyImport_ImportModule("speech_text_frontend");
  if (module) { targetFunction = PyObject_GetAttrString(module, "target"); Py_DECREF(module); }
  pythonReady = targetFunction && PyCallable_Check(targetFunction);
  // Calls may arrive on a different GCD worker even though the queue is serial.
  PyEval_SaveThread();
  return pythonReady;
}
}

NSString *FlashCardsPronunciationTarget(NSString *text, NSString *language, NSError **error) {
  if (!initializePython()) {
    if (error) *error = [NSError errorWithDomain:@"FlashCardsSpeech" code:1 userInfo:nil];
    return nil;
  }
  PyGILState_STATE gil = PyGILState_Ensure();
  PyObject *output = PyObject_CallFunction(targetFunction, "ss", text.UTF8String, language.UTF8String);
  NSString *result = nil;
  if (output && PyUnicode_Check(output)) {
    const char *value = PyUnicode_AsUTF8(output);
    if (value) result = [NSString stringWithUTF8String:value];
  }
  if (!result) {
    // Do not leak reference text or interpreter internals into persistent logs.
    PyErr_Clear();
    if (error) *error = [NSError errorWithDomain:@"FlashCardsSpeech" code:2 userInfo:nil];
  }
  Py_XDECREF(output); PyGILState_Release(gil);
  return result;
}
