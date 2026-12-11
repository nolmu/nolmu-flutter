#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint nolmu.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'nolmu'
  s.version          = '0.1.0'
  s.summary          = 'Nolmu deep links for Flutter apps.'
  s.description      = <<-DESC
Receive and resolve Nolmu links, with deferred links through the system paste button.
                       DESC
  s.homepage         = 'https://nolmu.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Nolmu' => 'https://nolmu.com' }
  s.source           = { :path => '.' }
  s.source_files = 'nolmu/Sources/nolmu/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  # privacy manifest: the SDK reads and writes one UserDefaults flag (reason CA92.1)
  s.resource_bundles = {'nolmu_privacy' => ['nolmu/Sources/nolmu/PrivacyInfo.xcprivacy']}
end
