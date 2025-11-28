class Agent
  def initialize(logger:, llm_client:, tools: [])
    @logger = logger
    @llm_client = llm_client
    @tools = tools
    @conversation_history = []
    @system_prompt = "You are a puzzel solving assistant. Try to solve any puzzles with the tools available to you."
  end

  def run
    @logger.info "Agent started. Type 'exit' to quit."
    @logger.blank_line

    # The core logic of agentic systems is the listen-think-act loop.
    # Listen for user input and send it to an LLM for processing along with
    # system prompt and tool definitions. The LLM decides if it needs to use
    # tools or just respond with text. The #act method deals with the LLM
    # response.
    loop do
      user_input = listen
      break if user_input == :exit

      final_response = loop do
        # If `act` returns a string, we have our final response
        # Otherwise, act added tool results to history, so loop continues
        result = act(think)
        break result if result.is_a?(String)
      end

      @logger.info "agent > #{final_response}"
      @logger.blank_line
    end

    @logger.blank_line
    @logger.info "Agent stopped."
  end

  private

  def listen
    @logger.prompt "user > "
    user_input = gets.chomp
    return :exit if user_input.downcase == 'exit'

    @conversation_history << { role: 'user', content: user_input }
    user_input
  end

  def think
    @logger.blank_line
    @logger.info "... thinking ..."
    @logger.blank_line

    tool_definitions = @tools.map(&:definition)

    @llm_client.query(
      messages: @conversation_history,
      tools: tool_definitions,
      system: @system_prompt,
      max_tokens: 1024
    )
  end

  def act(response_data)
    @conversation_history << { role: 'assistant', content: response_data['content'] }

    if response_data['stop_reason'] == 'tool_use'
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

      @conversation_history << { role: 'user', content: tool_results }

      nil # Return nil to signal we should continue the think-act loop
    else
      text_content = response_data['content'].find { |block| block['type'] == 'text' }
      text_content ? text_content['text'] : 'No response'
    end
  end

  def execute_tool(tool_name, input)
    tool = @tools.find { |t| t.name == tool_name }
    tool ? tool.execute(input) : "Unknown tool: #{tool_name}"
  rescue StandardError => e
    "Error executing tool #{tool_name}: #{e.message}"
  end
end
