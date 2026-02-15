Pod::Spec.new do |s|
  s.name             = 'face_gate_coreml'
  s.version          = '0.1.0'
  s.summary          = 'CoreML age estimation provider for face_gate.'
  s.description      = <<-DESC
CoreML-based on-device age estimation for iOS and macOS.
                       DESC
  s.homepage         = 'https://github.com/FlutterPlaza/face_gate'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'FlutterPlaza' => 'info@flutterplaza.com' }
  s.source           = { :http => 'https://github.com/FlutterPlaza/face_gate' }

  s.ios.deployment_target = '13.0'
  s.osx.deployment_target = '10.15'

  s.source_files = 'Classes/**/*.swift'
  s.resources    = ['Classes/Models/*.mlmodelc']

  s.dependency 'Flutter'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
