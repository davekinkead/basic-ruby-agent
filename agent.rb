# Main agent that orchestrates the listen-think-do loop
class Agent
  def initialize(llm_client, tools)
    @llm = llm_client
    @tools = tools
    @conversation_history = []
  end

  def run
    puts "Agent started. Type 'exit' to quit.\n\n"

    loop do
      # 1. LISTEN - Get user input
      print "You: "
      user_input = gets.chomp
      break if user_input.downcase == 'exit'

      @conversation_history << { role: 'user', content: user_input }

      # 2. THINK - Send to LLM with tool definitions
      puts "\n[Agent is thinking...]"
      response = @llm.chat(
        messages: @conversation_history,
        tools: @tools.map(&:definition)
      )

      # 3. Check if LLM wants to use tools
      if response[:tool_calls]
        puts "[Agent wants to use tools: #{response[:tool_calls].map { |tc| tc[:name] }.join(', ')}]"

        # 4. DO - Execute tools
        tool_results = execute_tools(response[:tool_calls])

        # 5. THINK AGAIN - Send tool results back to LLM
        @conversation_history << {
          role: 'assistant',
          tool_calls: response[:tool_calls]
        }
        @conversation_history << {
          role: 'tool',
          content: tool_results
        }

        puts "[Agent processing tool results...]"
        response = @llm.chat(
          messages: @conversation_history,
          tools: @tools.map(&:definition)
        )
      end

      # 6. Return final response
      @conversation_history << { role: 'assistant', content: response[:content] }
      puts "\nAgent: #{response[:content]}\n\n"
    end

    puts "Agent stopped."
  end

  private

  def execute_tools(tool_calls)
    results = tool_calls.map do |call|
      tool = @tools.find { |t| t.name == call[:name] }

      if tool
        puts "  → Executing #{call[:name]} with #{call[:arguments]}"
        result = tool.execute(call[:arguments])
        puts "  → Result: #{result}"
        result
      else
        "Error: Tool #{call[:name]} not found"
      end
    end

    results.join("\n")
  end
end
