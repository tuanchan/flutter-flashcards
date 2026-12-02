require 'xcodeproj'
project = Xcodeproj::Project.open(File.join(__dir__, 'Runner.xcodeproj'))
runner = project.targets.find { |t| t.name == 'Runner' }
target = project.targets.find { |t| t.name == 'ShareImport' }
unless target
  target = project.new_target(:app_extension, 'ShareImport', :ios, '13.0')
  group = project.main_group.new_group('ShareImport', 'ShareImport')
  source = group.new_file('ShareViewController.swift')
  group.new_file('Info.plist')
  group.new_file('ShareImport.entitlements')
  target.source_build_phase.add_file_reference(source)
  runner.add_dependency(target)
  phase = runner.new_copy_files_build_phase('Embed App Extensions')
  phase.dst_subfolder_spec = '13'
  file = phase.add_file_reference(target.product_reference)
  file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
end
# Embed before Flutter's Thin Binary script, which reads the completed app bundle.
# Appending this phase after that script creates an Xcode dependency cycle.
embed_phase = runner.copy_files_build_phases.find { |p| p.name == 'Embed App Extensions' }
thin_phase = runner.shell_script_build_phases.find { |p| p.name == 'Thin Binary' }
if embed_phase && thin_phase
  runner.build_phases.delete(embed_phase)
  runner.build_phases.insert(runner.build_phases.index(thin_phase), embed_phase)
end
target.build_configurations.each do |config|
  config.build_settings.merge!({
    'PRODUCT_NAME' => '$(TARGET_NAME)',
    'PRODUCT_BUNDLE_IDENTIFIER' => 'com.example.flutterflashcard.ShareImport',
    'INFOPLIST_FILE' => 'ShareImport/Info.plist',
    'CODE_SIGN_ENTITLEMENTS' => 'ShareImport/ShareImport.entitlements',
    'SWIFT_VERSION' => '5.0',
    'APPLICATION_EXTENSION_API_ONLY' => 'YES',
    'SKIP_INSTALL' => 'YES',
    'TARGETED_DEVICE_FAMILY' => '1,2',
    'IPHONEOS_DEPLOYMENT_TARGET' => '13.0',
    'LD_RUNPATH_SEARCH_PATHS' => '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
  })
end
runner.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end
project.save
