# Mock LLM client for testing the agent without a real LLM API
# This simulates the behavior of an LLM with tool calling capabilities
class MockLLM
  def chat(messages:, tools:)
    # Get the last user message
    last_message = messages.reverse.find { |m| m[:role] == 'user' }
    return { content: "I don't understand." } unless last_message

    user_input = last_message[:content].downcase

    # Check if we just received tool results
    if messages.last[:role] == 'tool'
      # Format the tool results into a natural response
      tool_results = messages.last[:content]
      return { content: "Based on the results: #{tool_results}" }
    end

    # Simulate LLM deciding to use tools based on keywords
    if user_input.include?('calculate') || user_input.include?('add') || user_input.include?('multiply')
      # Extract numbers and operation (very basic parsing)
      numbers = user_input.scan(/\d+/).map(&:to_i)
      operation = determine_operation(user_input)

      if numbers.length >= 2
        return {
          tool_calls: [
            {
              name: 'calculator',
              arguments: {
                'operation' => operation,
                'a' => numbers[0],
                'b' => numbers[1]
              }
            }
          ]
        }
      end
    elsif user_input.include?('search') || user_input.include?('find') || user_input.include?('look up')
      # Extract search query (everything after trigger words)
      query = extract_search_query(user_input)

      return {
        tool_calls: [
          {
            name: 'search',
            arguments: {
              'query' => query
            }
          }
        ]
      }
    elsif user_input.include?('weather')
      # Direct weather search
      return {
        tool_calls: [
          {
            name: 'search',
            arguments: {
              'query' => user_input
            }
          }
        ]
      }
    end

    # Default: just respond with text
    { content: "I understand you said: '#{last_message[:content]}'. I'm a mock LLM, so I have limited responses. Try asking me to calculate something or search for information!" }
  end

  private

  def determine_operation(input)
    return 'add' if input.include?('add') || input.include?('+')
    return 'subtract' if input.include?('subtract') || input.include?('-')
    return 'multiply' if input.include?('multiply') || input.include?('*')
    return 'divide' if input.include?('divide') || input.include?('/')
    'add' # default
  end

  def extract_search_query(input)
    # Remove common trigger words
    query = input.gsub(/search for|search|find|look up|what is|who is/, '').strip
    query.empty? ? input : query
  end
end
