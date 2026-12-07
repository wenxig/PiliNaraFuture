require 'fileutils'

# CocoaPods reads the plugin through Flutter's generated symlink. Stage only its
# build inputs locally so selecting the full FFmpeg build never edits pub-cache.
def use_media_kit_audio_filters(plugin_dir, platform, version, sha256)
  name = "media_kit_libs_#{platform}_video"
  link = File.join(plugin_dir, name)
  source = File.realpath(link)
  staged = File.expand_path("../build/media_kit/#{platform}-#{sha256}", __dir__)
  native = File.join(staged, platform)
  FileUtils.mkdir_p(native)
  FileUtils.cp(File.join(source, 'LICENSE'), staged)
  %W[Classes create_framework_symlinks.sh #{name}.podspec].each do |entry|
    FileUtils.cp_r(File.join(source, platform, entry), native)
  end

  makefile = File.read(File.join(source, platform, 'Makefile'))
  unless makefile.include?("MPV_XCFRAMEWORKS_VERSION=#{version}") && makefile.include?('video-default.tar.gz')
    raise "Review the #{name} framework version and checksum"
  end
  makefile.sub!('video-default.tar.gz', 'video-encodersgpl.tar.gz')
  makefile.sub!(/^MPV_XCFRAMEWORKS_SHA256SUM=\h+/, "MPV_XCFRAMEWORKS_SHA256SUM=#{sha256}")
  File.write(File.join(native, 'Makefile'), makefile)
  raise "Failed to prepare #{name}" unless system('make', chdir: native)

  File.unlink(link)
  File.symlink(staged, link)
end
