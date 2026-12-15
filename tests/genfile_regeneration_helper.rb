require 'ridl/runner'
require 'ridl/genfile'
require 'tmpdir'

# Generates a file with a regeneration section, replaces the section's
# default content with user code, optionally converts the file to Windows
# line endings, regenerates it and returns the regenerated content.
module GenFileRegeneration
  def regenerate(opts = {}, eol: :lf, sectionid: 'user')
    opts = { regen_keep_header: false }.merge(opts)
    Dir.mktmpdir do |dir|
      path = File.join(dir, 'x.cpp')
      IDL::GenFile.transaction do
        IDL::GenFile.new(path, opts).write_regen_section(sectionid, default_content: 'default')
      end
      txt = File.read(path).sub("default\n", "user code\n")
      txt = txt.gsub("\n", "\r\n") if eol == :crlf
      File.binwrite(path, txt)
      IDL::GenFile.transaction do
        IDL::GenFile.new(path, opts.merge(regenerate: true)).write_regen_section(sectionid, default_content: 'default')
      end
      File.binread(path)
    end
  end
end
