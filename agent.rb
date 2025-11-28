require 'net/http'
require 'json'
require 'dotenv/load'

# Simplified agent demonstrating the listen-think-do loop
class Agent
  ANTHROPIC_API_URL = 'https://api.anthropic.com/v1/messages'
  ANTHROPIC_VERSION = '2023-06-01'
  MODEL = 'claude-sonnet-4-5-20250929'

  def initialize
    @api_key = ENV['CLAUDE_API_KEY']
    raise "CLAUDE_API_KEY not found in environment" unless @api_key

    @conversation_history = []
  end

  def run
    puts "Agent started. Type 'exit' to quit.\n\n"

    loop do
      # 1. LISTEN - Get user input
      print "user > "
      user_input = gets.chomp
      break if user_input.downcase == 'exit'

      # Add user message to conversation history
      @conversation_history << { role: 'user', content: user_input }

      # 2. THINK - Query the LLM
      puts "\n... thinking ...\n\n"
      response = query_claude

      # 3. DO - Display the response
      puts "agent > #{response}\n\n"

      # Add assistant response to conversation history
      @conversation_history << { role: 'assistant', content: response }
    end

    puts "\nAgent stopped."
  end

  private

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
      messages: @conversation_history
    }.to_json

    response = http.request(request)

    if response.code == '200'
      parsed = JSON.parse(response.body)
      parsed['content'][0]['text']
    else
      "Error: #{response.code} - #{response.body}"
    end
  rescue StandardError => e
    "Error querying Claude: #{e.message}"
  end
end
