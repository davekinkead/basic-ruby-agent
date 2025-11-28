require 'net/http'
require 'json'

# Client for interacting with the Anthropic API
class LLMClient
  ANTHROPIC_API_URL = 'https://api.anthropic.com/v1/messages'
  ANTHROPIC_VERSION = '2023-06-01'

  def initialize(api_key:, model: 'claude-sonnet-4-5-20250929')
    raise "API key is required" if api_key.nil? || api_key.empty?

    @api_key = api_key
    @model = model
  end

  def query(messages:, tools:, system: nil, max_tokens: 1024)
    uri = URI(ANTHROPIC_API_URL)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(uri.path)
    request['Content-Type'] = 'application/json'
    request['x-api-key'] = @api_key
    request['anthropic-version'] = ANTHROPIC_VERSION

    body = {
      model: @model,
      max_tokens: max_tokens,
      messages: messages,
      tools: tools
    }
    body[:system] = system if system

    request.body = body.to_json

    response = http.request(request)

    if response.code == '200'
      JSON.parse(response.body)
    else
      raise "API Error: #{response.code} - #{response.body}"
    end
  rescue StandardError => e
    raise "Error querying LLM: #{e.message}"
  end
end
