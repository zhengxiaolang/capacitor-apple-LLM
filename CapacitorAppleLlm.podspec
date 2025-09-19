Pod::Spec.new do |s|
  s.name = 'CapacitorAppleLlm'
  s.version = '0.1.0'
  s.summary = 'Capacitor plugin to access Apple Foundation Models on iOS'
  s.license = 'MIT'
  s.homepage = 'https://github.com/zhengxiaolang/capacitor-apple-LLM'
  s.author = 'cipace'
  s.source = { :path => '.' }
  s.source_files = 'ios/Sources/**/*.swift', 'ios/Sources/**/*.m'
  s.ios.deployment_target  = '18.0'
  s.swift_version = '5.0'
  s.dependency 'Capacitor'
  s.frameworks = 'FoundationModels', 'Speech', 'AVFoundation'
end


