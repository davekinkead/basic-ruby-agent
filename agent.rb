require_relative 'logger'
require_relative 'llm_client'

# Simplified agent demonstrating the listen-think-do loop
class Agent
  def initialize(logger: Logger.new, llm_client:, tools: [])
    @logger = logger
    @llm_client = llm_client
    @tools = tools
    @conversation_history = []
    @system_prompt = "You are a puzzel solving assistant. Try to solve any puzzles with the tools available to you."
  end

  def run
    @logger.info "Agent started. Type 'exit' to quit."
    @logger.blank_line

    loop do
      # 1. LISTEN - Get user input
      user_input = listen
      break if user_input == :exit

      @logger.blank_line
      @logger.info "... thinking ..."
      @logger.blank_line

      # 2. THINK-ACT LOOP - Continue until we get a final response
      final_response = loop do
        # 2a. THINK - Query the LLM
        response_data = think

        # 2b. ACT - Handle the response
        result = act(response_data)

        # If act returns a string, we have our final response
        break result if result.is_a?(String)

        # Otherwise, act added tool results to history, so loop continues
      end

      # Display final response
      @logger.info "agent > #{final_response}"
      @logger.blank_line
    end

    @logger.blank_line
    @logger.info "Agent stopped."
  end

  private

  # 1. LISTEN - Get user input and add to conversation history
  def listen
    @logger.prompt "user > "
    user_input = gets.chomp
    return :exit if user_input.downcase == 'exit'

    # Add user message to conversation history
    @conversation_history << { role: 'user', content: user_input }
    user_input
  end

  # 2. THINK - Query the LLM
  def think
    tool_definitions = @tools.map(&:definition)

    @llm_client.query(
      messages: @conversation_history,
      tools: tool_definitions,
      system: @system_prompt,
      max_tokens: 1024
    )
  end

  # 3. ACT - Handle a single response (execute tools or return final text)
  def act(response_data)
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

      # Return nil to signal we should continue the think-act loop
      nil
    else
      # Extract and return final text response
      text_content = response_data['content'].find { |block| block['type'] == 'text' }
      text_content ? text_content['text'] : 'No response'
    end
  end

  def execute_tool(tool_name, input)
    tool = @tools.find { |t| t.name == tool_name }

    if tool
      tool.execute(input)
    else
      "Unknown tool: #{tool_name}"
    end
  rescue StandardError => e
    "Error executing tool #{tool_name}: #{e.message}"
  end
end
