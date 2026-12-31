# frozen_string_literal: true

module Destatis
  class Error < StandardError; end

  # A download with job: true was queued. Fetch it later with result_file(name).
  class JobStarted < Error
    def name
      message[/\S+_\d+/]
    end
  end
end
