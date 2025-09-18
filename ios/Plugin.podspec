Pod::Spec.new do |s|
  s.name = 'AppleLLM'
  s.version = '0.1.0'
  s.summary = 'Capacitor plugin to access Apple Foundation Models on iOS'
  s.license = 'MIT'
  s.homepage = 'https://github.com/zhengxiaolang/capacitor-apple-LLM'
  s.author = 'cipace'
  s.source = { :path => '.' }
  s.source_files = 'Sources/**/*.swift', 'Sources/**/*.m'
  s.ios.deployment_target  = '18.0'
  s.swift_version = '5.0'
  s.dependency 'Capacitor'
  # FoundationModels is an Apple system framework on iOS 26+
  s.frameworks = 'FoundationModels'
end


