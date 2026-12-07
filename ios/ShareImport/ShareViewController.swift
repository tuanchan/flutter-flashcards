import UIKit

final class ShareViewController: UIViewController, UIDocumentPickerDelegate {
  private let titleField = UITextField()
  private let language = UISegmentedControl(items: ["Anh", "Trung", "Nhật", "Hàn"])
  private let preview = UITextView()
  private let status = UILabel()
  private let save = UIButton(type: .system)
  private let activity = UIActivityIndicatorView(style: .medium)
  private let maxBytes = 10 * 1024 * 1024
  private var exportURL: URL?
  private var receivedData: Data?
  private var completed = false
  private var sharedRoot: URL? {
    FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.example.flutterflashcard.import")
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    titleField.borderStyle = .roundedRect
    titleField.placeholder = "Tên học phần"
    language.selectedSegmentIndex = 0
    preview.isEditable = true
    preview.font = .systemFont(ofSize: 16)
    let previewHeight = preview.heightAnchor.constraint(equalToConstant: 240)
    previewHeight.priority = .defaultHigh
    previewHeight.isActive = true
    status.numberOfLines = 0
    status.text = sharedRoot == nil
      ? "Lưu TXT vào Tệp, sau đó mở tệp bằng Studiphe để nhập. Bạn có thể sửa tên và nội dung trước khi lưu."
      : "Chọn ngôn ngữ, sửa tên và nội dung. Mở Studiphe để xem trước định dạng và xác nhận nhập."
    save.setTitle(sharedRoot == nil ? "Lưu TXT vào Tệp" : "Lưu để nhập trong Studiphe", for: .normal)
    save.isEnabled = false
    save.addTarget(self, action: #selector(store), for: .touchUpInside)
    if sharedRoot != nil {
      // Receive immediately; editing and language selection belong to the app.
      titleField.isHidden = true
      language.isHidden = true
      preview.isHidden = true
      save.isHidden = true
      status.text = "Đang lưu TXT vào Studiphe…"
      activity.startAnimating()
    }
    let cancel = UIButton(type: .system)
    cancel.setTitle("Đóng", for: .normal)
    cancel.addTarget(self, action: #selector(close), for: .touchUpInside)
    let stack = UIStackView(arrangedSubviews: [activity, titleField, language, preview, status, save, cancel])
    stack.axis = .vertical
    stack.spacing = 16
    stack.translatesAutoresizingMaskIntoConstraints = false
    let scroll = UIScrollView()
    scroll.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(scroll)
    scroll.addSubview(stack)
    NSLayoutConstraint.activate([
      scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
      scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
      scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 20),
      stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -20),
      stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 20),
      stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -20),
      stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -40)
    ])
    loadText()
  }

  private func decode(_ data: Data) -> String? {
    if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]) {
      return String(data: data, encoding: .utf16)
    }
    return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .utf16)
  }

  private func loadText() {
    let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
    let types = ["public.file-url", "public.plain-text", "public.text"]
    for provider in items.flatMap({ $0.attachments ?? [] }) {
      guard let type = types.first(where: { provider.hasItemConformingToTypeIdentifier($0) }) else { continue }
      provider.loadItem(forTypeIdentifier: type, options: nil) { [weak self] item, error in
        guard let self = self else { return }
        var text: String?
        var sourceData: Data?
        var name = "Import TXT"
        if let url = item as? URL, url.isFileURL {
          let access = url.startAccessingSecurityScopedResource()
          defer { if access { url.stopAccessingSecurityScopedResource() } }
          let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
          if size <= self.maxBytes, let data = try? Data(contentsOf: url), data.count <= self.maxBytes {
            text = self.decode(data)
            sourceData = data
            name = url.deletingPathExtension().lastPathComponent
          }
        } else if let value = item as? String, value.utf8.count <= self.maxBytes {
          text = value
        } else if let data = item as? Data, data.count <= self.maxBytes {
          text = self.decode(data)
          sourceData = data
        }
        DispatchQueue.main.async {
          guard !self.completed else { return }
          self.activity.stopAnimating()
          guard let text = text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            self.status.text = error?.localizedDescription ?? "Không đọc được TXT UTF-8/UTF-16 (tối đa 10 MB). Hãy lưu tệp vào Tệp rồi mở bằng Studiphe."
            return
          }
          self.preview.text = text
          self.titleField.text = name
          self.receivedData = sourceData
          self.save.isEnabled = true
          if self.sharedRoot != nil { self.store() }
        }
      }
      return
    }
    activity.stopAnimating()
    status.text = "Không tìm thấy nội dung TXT. Hãy chọn tệp TXT rồi chia sẻ lại."
  }

  @objc private func store() {
    guard !completed else { return }
    let text = preview.text ?? ""
    guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      status.text = "Nội dung TXT đang trống."; return
    }
    guard text.utf8.count <= maxBytes else {
      status.text = "Nội dung vượt quá 10 MB. Hãy chia thành các tệp nhỏ hơn."; return
    }
    var copiedFile: URL?
    do {
      guard let root = sharedRoot else { try exportText(text); return }
      let directory = root.appendingPathComponent("Imports", isDirectory: true)
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      let identifier = UUID().uuidString
      let received = root.appendingPathComponent("ReceivedTXT", isDirectory: true)
      try FileManager.default.createDirectory(at: received, withIntermediateDirectories: true)
      let rawName = (titleField.text ?? "Import TXT")
        .replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
      let file = received.appendingPathComponent(identifier + "-" + String(rawName.prefix(100)))
        .appendingPathExtension("txt")
      // Preserve the original TXT bytes, including UTF-16 encoding when present.
      try (receivedData ?? Data(text.utf8)).write(to: file, options: .atomic)
      copiedFile = file
      let payload = ["name": titleField.text ?? "Import TXT", "content": text]
      try JSONSerialization.data(withJSONObject: payload).write(to: directory.appendingPathComponent(identifier + ".json"), options: .atomic)
      save.isEnabled = false
      completed = true
      extensionContext?.completeRequest(returningItems: nil)
    } catch {
      if let file = copiedFile { try? FileManager.default.removeItem(at: file) }
      status.text = "Không lưu được TXT: \(error.localizedDescription)"
      save.setTitle("Thử lưu lại", for: .normal)
      save.isHidden = false
      save.isEnabled = true
    }
  }

  private func exportText(_ text: String) throws {
    // Files export remains available when re-signing removes App Groups.
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let rawName = (titleField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let name = (rawName.isEmpty ? "Import TXT" : rawName)
      .replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
    let file = directory.appendingPathComponent(String(name.prefix(100))).appendingPathExtension("txt")
    try text.write(to: file, atomically: true, encoding: .utf8)
    exportURL = file
    let picker = UIDocumentPickerViewController(url: file, in: .exportToService)
    picker.delegate = self
    present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    status.text = "Đã xuất TXT. Trong Tệp, mở tệp vừa lưu bằng Studiphe để chọn ngôn ngữ và nhập thẻ."
    removeExport()
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { removeExport() }

  private func removeExport() {
    if let file = exportURL { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
    exportURL = nil
  }

  @objc private func close() {
    guard !completed else { return }
    completed = true
    removeExport()
    extensionContext?.completeRequest(returningItems: nil)
  }
}
