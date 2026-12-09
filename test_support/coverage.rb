if ENV["COVERAGE"] == "1"
  require "simplecov"
  SimpleCov.start do
    command_name ENV.fetch("COVERAGE_SUITE")
    coverage_dir "coverage/#{ENV.fetch('COVERAGE_SUITE')}"
    track_files "app/{models,controllers,helpers}/**/*.rb"
    add_filter { |file| !file.filename.match?(%r{/app/(models|controllers|helpers)/}) }
    formatter SimpleCov::Formatter::SimpleFormatter
    merge_timeout 3600
  end
end
