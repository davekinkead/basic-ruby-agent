require_relative 'base_tool'

# Tool for reading file contents with optional pattern matching
class ReadFileTool < BaseTool
  tool_name 'read_file'
  tool_description 'Read the contents of a file, or search for lines matching a pattern within the file. Returns either full file contents or matching lines with line numbers.'

  input_property :file_path,
    type: 'string',
    description: 'The path to the file to read',
    required: true

  input_property :pattern,
    type: 'string',
    description: 'Optional regex pattern to search for within the file. If provided, only matching lines will be returned with their line numbers. Search is case-insensitive.'

  def execute(input)
    file_path = input['file_path']
    pattern = input['pattern']

    unless File.exist?(file_path)
      return "File not found: #{file_path}"
    end

    unless File.file?(file_path)
      return "Path is not a file: #{file_path}"
    end

    content = File.read(file_path)

    if pattern
      # Search for matching lines
      matching_lines = []
      content.each_line.with_index(1) do |line, line_number|
        if line.match?(Regexp.new(pattern, Regexp::IGNORECASE))
          matching_lines << "#{line_number}: #{line.chomp}"
        end
      end

      if matching_lines.empty?
        "No lines matching pattern '#{pattern}' found in #{file_path}"
      else
        "Found #{matching_lines.length} matching line(s) in #{file_path}:\n" + matching_lines.join("\n")
      end
    else
      # Return full file contents
      "Contents of #{file_path}:\n#{content}"
    end
  rescue StandardError => e
    "Error reading file: #{e.message}"
  end
end
