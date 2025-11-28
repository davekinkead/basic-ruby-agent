require_relative '../tool'

# Mock search tool that simulates web search
class SearchTool < Tool
  def initialize
    @name = 'search'
  end

  def definition
    {
      name: 'search',
      description: 'Search the web for information',
      parameters: {
        type: 'object',
        properties: {
          query: {
            type: 'string',
            description: 'The search query'
          }
        },
        required: ['query']
      }
    }
  end

  def execute(arguments)
    query = arguments['query']

    # Mock search results based on query keywords
    results = case query.downcase
    when /weather/
      "Current weather: Sunny, 22°C"
    when /paris/
      "Paris is the capital of France, population ~2.2 million"
    when /ruby/
      "Ruby is a dynamic, open source programming language created by Yukihiro Matsumoto"
    else
      "Search results for '#{query}': Found 3 articles about #{query}"
    end

    results
  end
end
