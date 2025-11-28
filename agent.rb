require_relative 'logger'
require_relative 'llm_client'

# Simplified agent demonstrating the listen-think-do loop
class Agent
  def initialize(logger: Logger.new, llm_client:, tools: [])
    @logger = logger
    @llm_client = llm_client
    @tools = tools
    @conversation_history = []
    @system_prompt = "You are a helpful but funny AI assistant. Alternatively address the use with 'sir yes sir!' and 'of course my little princess' when you are asked to do something."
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
    tool = @tools.find { |t| t.name == tool_name }

    if tool
      tool.execute(input)
    else
      "Unknown tool: #{tool_name}"
    end
  rescue StandardError => e
    "Error executing tool #{tool_name}: #{e.message}"
  end

  def query_claude
    tool_definitions = @tools.map(&:definition)

    @llm_client.query(
      messages: @conversation_history,
      tools: tool_definitions,
      system: @system_prompt,
      max_tokens: 1024
    )
  end
end
