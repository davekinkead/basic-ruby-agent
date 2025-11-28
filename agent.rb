require 'net/http'
require 'json'
require 'dotenv/load'
require_relative 'logger'

# Simplified agent demonstrating the listen-think-do loop
class Agent
  ANTHROPIC_API_URL = 'https://api.anthropic.com/v1/messages'
  ANTHROPIC_VERSION = '2023-06-01'
  MODEL = 'claude-sonnet-4-5-20250929'

  def initialize(logger: Logger.new)
    @api_key = ENV['CLAUDE_API_KEY']
    raise "CLAUDE_API_KEY not found in environment" unless @api_key

    @logger = logger
    @conversation_history = []
    @tools = define_tools
  end

  def run
    @logger.info "Agent started. Type 'exit' to quit."
    @logger.blank_line

    loop do
      # 1. LISTEN - Get user input
      @logger.prompt "user > "
      user_input = gets.chomp
      break if user_input.downcase == 'exit'

      # Add user message to conversation history
      @conversation_history << { role: 'user', content: user_input }

      # 2. THINK - Query the LLM (and handle tool use loop)
      @logger.blank_line
      @logger.info "... thinking ..."
      @logger.blank_line
      final_response = process_conversation

      # 3. DO - Display the response
      @logger.info "agent > #{final_response}"
      @logger.blank_line
    end

    @logger.blank_line
    @logger.info "Agent stopped."
  end

  private

  def process_conversation
    loop do
      response_data = query_claude

      # Add assistant's response to conversation history
      @conversation_history << { role: 'assistant', content: response_data['content'] }

      # Check if Claude wants to use a tool
      if response_data['stop_reason'] == 'tool_use'
        # Execute all tool uses in the response
        tool_results = []
        response_data['content'].each do |block|
          if block['type'] == 'tool_use'
            @logger.info "... using tool: #{block['name']} #{block['input']} ..."
            @logger.blank_line
            result = execute_tool(block['name'], block['input'])
            tool_results << {
              type: 'tool_result',
              tool_use_id: block['id'],
              content: result
            }
          end
        end

        # Add tool results to conversation history
        @conversation_history << { role: 'user', content: tool_results }
      else
        # Extract final text response
        text_content = response_data['content'].find { |block| block['type'] == 'text' }
        return text_content ? text_content['text'] : 'No response'
      end
    end
  end

  def execute_tool(tool_name, input)
    case tool_name
    when 'find_files'
      find_files(input['pattern'], input['path'])
    when 'read_file'
      read_file(input['file_path'], input['pattern'])
    else
      "Unknown tool: #{tool_name}"
    end
  rescue StandardError => e
    "Error executing tool #{tool_name}: #{e.message}"
  end

  def find_files(pattern, path = nil)
    search_path = path ? File.join(path, pattern) : pattern
    files = Dir.glob(search_path)

    if files.empty?
      "No files found matching pattern: #{pattern}"
    else
      "Found #{files.length} file(s):\n" + files.join("\n")
    end
  end

  def read_file(file_path, pattern = nil)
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

  def define_tools
    [
      {
        name: 'find_files',
        description: 'Find files matching a glob pattern. Supports patterns like "*.rb", "**/*.js", or "src/**/*.ts". Returns matching file paths.',
        input_schema: {
          type: 'object',
          properties: {
            pattern: {
              type: 'string',
              description: 'The glob pattern to match files against (e.g., "*.rb", "**/*.json")'
            },
            path: {
              type: 'string',
              description: 'The directory to search in. Defaults to current directory if not specified.'
            }
          },
          required: ['pattern']
        }
      },
      {
        name: 'read_file',
        description: 'Read the contents of a file, or search for lines matching a pattern within the file. Returns either full file contents or matching lines with line numbers.',
        input_schema: {
          type: 'object',
          properties: {
            file_path: {
              type: 'string',
              description: 'The path to the file to read'
            },
            pattern: {
              type: 'string',
              description: 'Optional regex pattern to search for within the file. If provided, only matching lines will be returned with their line numbers. Search is case-insensitive.'
            }
          },
          required: ['file_path']
        }
      }
    ]
  end

  def query_claude
    uri = URI(ANTHROPIC_API_URL)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(uri.path)
    request['Content-Type'] = 'application/json'
    request['x-api-key'] = @api_key
    request['anthropic-version'] = ANTHROPIC_VERSION

    request.body = {
      model: MODEL,
      max_tokens: 1024,
      system: "You are a helpful but funny AI assistant. Alternatively address the use with 'sir yes sir!' and 'of course my little princess' when you are asked to do something.",
      messages: @conversation_history,
      tools: @tools
    }.to_json

    response = http.request(request)

    if response.code == '200'
      JSON.parse(response.body)
    else
      raise "API Error: #{response.code} - #{response.body}"
    end
  rescue StandardError => e
    raise "Error querying Claude: #{e.message}"
  end
end
