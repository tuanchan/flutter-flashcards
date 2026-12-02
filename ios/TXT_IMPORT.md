# TXT import on iOS

Runner registers public.plain-text for Open In. Files are copied into a bounded
10 MB inbox before Flutter opens the editable Create Course page. UTF-8 and
UTF-16 are supported by the native file reader.

ShareImport is a native Share Extension with language, name and editable text.
It saves a pending JSON item to the shared App Group. Open Flash Cards afterwards
to review formatting and confirm saving. It does not use unsupported APIs to
force-launch the containing app.

On macOS run `ruby ios/configure_share_import.rb` before building (requires the
xcodeproj Ruby gem). GitHub Actions performs this automatically. The script is
idempotent and embeds ShareImport.appex in Runner.app.

For installation, sign Runner and ShareImport with the same team and provision
`group.com.example.flutterflashcard.import` for both targets. Re-signing tools
must preserve the embedded extension and App Groups entitlements. Without that
capability Open In still uses a private inbox. The Share Extension offers
"Lưu TXT vào Tệp" instead of a failing App Group save. Export the edited text,
then open that TXT in Flash Cards to select its language and confirm the import.
Direct shared-inbox delivery still requires correctly signed App Groups for
both targets; an unsigned build cannot grant that capability.
If changing bundle IDs, update both entitlements and both Swift files.

Build success does not verify iPhone share-sheet behavior or provisioning.
