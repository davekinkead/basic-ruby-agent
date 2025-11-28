require_relative 'base_tool'

# Tool for finding files matching a glob pattern
class FindFilesTool < BaseTool
  tool_name 'find_files'
  tool_description 'Find files matching a glob pattern. Supports patterns like "*.rb", "**/*.js", or "src/**/*.ts". Returns matching file paths.'

  input_property :pattern,
    type: 'string',
    description: 'The glob pattern to match files against (e.g., "*.rb", "**/*.json")',
    required: true

  input_property :path,
    type: 'string',
    description: 'The directory to search in. Defaults to current directory if not specified.'

  def execute(input)
    pattern = input['pattern']
    path = input['path']

    search_path = path ? File.join(path, pattern) : pattern
    files = Dir.glob(search_path)

    if files.empty?
      "No files found matching pattern: #{pattern}"
    else
      "Found #{files.length} file(s):\n" + files.join("\n")
    end
  rescue StandardError => e
    "Error finding files: #{e.message}"
  end
end
