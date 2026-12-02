Pod::Spec.new do |s|
  s.name = 'ToeicPronunciada'
  s.version = '1.1.7'
  s.summary = 'Offline English, German, Japanese, Mandarin and Korean pronunciation scoring'
  s.homepage = 'https://github.com/moglearn/pronunciada'
  s.license = { :type => 'Apache-2.0', :file => 'Licenses/PRONUNCIADA-LICENSE' }
  s.author = { 'TOEIC Workspace' => 'local@example.invalid' }
  s.source = { :path => '.' }
  s.platform = :ios, '15.1'
  s.static_framework = true
  s.dependency 'Flutter'
  s.dependency 'onnxruntime-c', '1.23.0'
  s.source_files = 'Classes/*.{h,mm}', 'vendor/**/*.{h,cc,c}'
  s.public_header_files = 'Classes/ToeicPronunciadaPlugin.h'
  s.private_header_files = 'vendor/**/*.h'
  s.libraries = 'c++', 'iconv'
  s.frameworks = 'Accelerate'
  s.vendored_frameworks = 'Generated/Python.xcframework', 'Generated/Extensions/*.framework'
  s.vendored_libraries = 'Generated/OpenJTalk/lib/libopenjtalk.a'
  s.resources = 'Generated/Runtime/python', 'Generated/Runtime/g2p', 'Generated/Runtime/openjtalk-dictionary', 'Generated/Runtime/licenses'
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'CLANG_CXX_LANGUAGE_STANDARD' => 'c++17',
    'CLANG_CXX_LIBRARY' => 'libc++',
    'GCC_ENABLE_CPP_EXCEPTIONS' => 'YES',
    'HEADER_SEARCH_PATHS' => '$(inherited) "${PODS_TARGET_SRCROOT}/Generated/OpenJTalk/include" "${PODS_TARGET_SRCROOT}/vendor" "${PODS_TARGET_SRCROOT}/vendor/kissfft" "${PODS_ROOT}/onnxruntime-c/Headers"',
    'OTHER_CPLUSPLUSFLAGS' => '$(inherited) -ffp-contract=off',
    'GCC_PREPROCESSOR_DEFINITIONS' => '$(inherited) PRONUNCIADA_USE_ACCELERATE=1 kiss_fft=toeic_knf_kiss_fft kiss_fft_alloc=toeic_knf_kiss_fft_alloc kiss_fft_cleanup=toeic_knf_kiss_fft_cleanup kiss_fft_next_fast_size=toeic_knf_kiss_fft_next_fast_size kiss_fft_stride=toeic_knf_kiss_fft_stride kiss_fftr=toeic_knf_kiss_fftr kiss_fftr_alloc=toeic_knf_kiss_fftr_alloc kiss_fftri=toeic_knf_kiss_fftri'
  }
end
