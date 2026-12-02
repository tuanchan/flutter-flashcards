import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
  private let titleField = UITextField()
  private let language = UISegmentedControl(items: ["Anh", "Trung", "Nh?t", "H?n"])
  private let preview = UITextView()
  private let status = UILabel()
  private let save = UIButton(type: .system)
  private var content = ""

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    titleField.borderStyle = .roundedRect
    titleField.placeholder = "T?n h?c ph?n"
    language.selectedSegmentIndex = 0
    preview.isEditable = true
    preview.heightAnchor.constraint(equalToConstant: 240).isActive = true
    status.numberOfLines = 0
    status.text = "Ch?n ng?n ng?, s?a t?n/n?i dung. M? Flash Cards ?? xem tr??c ??nh d?ng v? x?c nh?n nh?p."
    save.setTitle("L?u ?? nh?p trong Flash Cards", for: .normal)
    save.isEnabled = false
    save.addTarget(self, action: #selector(store), for: .touchUpInside)
    let cancel = UIButton(type: .system)
    cancel.setTitle("??ng", for: .normal)
    cancel.addTarget(self, action: #selector(close), for: .touchUpInside)
    let stack = UIStackView(arrangedSubviews: [titleField, language, preview, status, save, cancel])
    stack.axis = .vertical; stack.spacing = 16; stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    NSLayoutConstraint.activate([stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20), stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20), stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)])
    let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
    guard let provider = items.flatMap({ $0.attachments ?? [] }).first(where: { $0.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) }) else { status.text = "Kh?ng t?m th?y file TXT."; return }
    provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { [weak self] item, error in
      var text: String?
      var name = "Import TXT"
      if let url = item as? URL {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        if let data = try? Data(contentsOf: url), data.count <= 10 * 1024 * 1024 {
          text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .utf16)
          name = url.deletingPathExtension().lastPathComponent
        }
      } else if let value = item as? String { text = value }
      else if let data = item as? Data, data.count <= 10 * 1024 * 1024 { text = String(data: data, encoding: .utf8) }
      DispatchQueue.main.async {
        guard let self = self else { return }
        guard let text = text, !text.isEmpty else { self.status.text = error?.localizedDescription ?? "Kh?ng ??c ???c TXT UTF-8/UTF-16 (t?i ?a 10 MB)."; return }
        self.content = text; self.preview.text = text; self.titleField.text = name; self.save.isEnabled = true
      }
    }
  }

  @objc private func store() {
    do {
      guard let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.example.flutterflashcard.import") else { status.text = "C?n k? c? app v? extension v?i c?ng quy?n App Groups."; return }
      let directory = root.appendingPathComponent("Imports", isDirectory: true)
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      let names = ["Ti?ng Anh (English)", "Ti?ng Trung Ph?n th? (Traditional Chinese)", "Ti?ng Nh?t (Japanese)", "Ti?ng H?n (Korean)"]
      let payload = ["name": titleField.text ?? "Import TXT", "content": preview.text ?? content, "language": names[language.selectedSegmentIndex]]
      try JSONSerialization.data(withJSONObject: payload).write(to: directory.appendingPathComponent(UUID().uuidString + ".json"), options: .atomic)
      status.text = "?? l?u. M? Flash Cards ?? tinh ch?nh ??nh d?ng v? nh?p th?."
      save.isEnabled = false
    } catch { status.text = error.localizedDescription }
  }
  @objc private func close() { extensionContext?.completeRequest(returningItems: nil) }
}
