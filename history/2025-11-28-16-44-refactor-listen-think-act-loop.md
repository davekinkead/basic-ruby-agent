# Conversation: Refactoring Agent to Expose Listen-Think-Act Loop

**Date:** November 28, 2025, 16:44
**Topic:** Refactoring the Agent class to better reflect the listen-think-act pattern with visible think-act sub-loop

---

## Initial Request

> **User:** I want to refactor @agent.rb so that it better reflects the listen-thing-do loop. Let's decompose #run into three methods listen, think, act (do is a reserved word). Think encapsulates querying the llm_client. Act should encapsulate dealing with the response, tool use, or final output.

**Assistant:** I'll help you refactor the `agent.rb` file to better reflect the listen-think-act loop. Let me analyze the current code structure and create a clearer separation of concerns.

### Current Structure Analysis

The `run` method currently handles everything: getting input, processing, and displaying output. The `process_conversation` method handles the LLM query loop and tool execution.

### Refactoring Approach

We need to separate these into three clear phases:

1. **Listen**: Get user input and add to conversation history
2. **Think**: Query the LLM (current `query_claude`)
3. **Act**: Handle the response - either execute tools or return final output

---

## First Refactoring Iteration

### Updated `run` Method

```ruby
def run
  @logger.info "Agent started. Type 'exit' to quit."
  @logger.blank_line

  loop do
    # 1. LISTEN - Get user input
    user_input = listen
    break if user_input == :exit

    # 2. THINK - Query the LLM
    @logger.blank_line
    @logger.info "... thinking ..."
    @logger.blank_line

    # 3. ACT - Handle response and tool execution loop
    final_response = act_until_complete

    # Display final response
    @logger.info "agent > #{final_response}"
    @logger.blank_line
  end

  @logger.blank_line
  @logger.info "Agent stopped."
end
```

### Extracted Methods

**1. Listen Method (lines 42-51)**

```ruby
# 1. LISTEN - Get user input and add to conversation history
def listen
  @logger.prompt "user > "
  user_input = gets.chomp
  return :exit if user_input.downcase == 'exit'

  # Add user message to conversation history
  @conversation_history << { role: 'user', content: user_input }
  user_input
end
```

**2. Think Method (lines 53-63)**

```ruby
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
```

**3. Act Until Complete Method (lines 65-98)**

```ruby
# 3. ACT - Handle response, execute tools if needed, return final response
def act_until_complete
  loop do
    response_data = think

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

      # Add tool results to conversation history and continue loop
      @conversation_history << { role: 'user', content: tool_results }
    else
      # Extract and return final text response
      text_content = response_data['content'].find { |block| block['type'] == 'text' }
      return text_content ? text_content['text'] : 'No response'
    end
  end
end
```

### Removed Methods

- `process_conversation` - functionality moved to `act_until_complete`
- `query_claude` - functionality moved to `think`

---

## Second Refactoring Iteration

> **User:** I'd prefer if the think-act sub loop was in #run. What would that look like?

**Assistant:** Good point! Let me refactor so the think-act loop is visible in the `#run` method itself. This will make the agentic loop even clearer.

### Reasoning

Instead of hiding the think-act loop inside `act_until_complete`, we'll expose it in `run` so you can see the iterative nature of the agent—it keeps thinking and acting until it gets a final response.

### Final `run` Method

```ruby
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
```

### Simplified `act` Method

The `act` method now handles a single response and uses return values to signal whether to continue the loop:

```ruby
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
```

---

## Final Code Structure

### Complete Agent Class

```ruby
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
```

---

## Summary

### Key Improvements

1. **The agentic loop is crystal clear in `#run`**: The listen-think-act pattern is visible at the top level, with the think-act sub-loop explicitly shown (lines 27-39)

2. **Three distinct methods for each phase:**
   - **`listen`**: Returns user input or `:exit` signal
   - **`think`**: Queries the LLM with current conversation history
   - **`act`**: Handles a single response - returns `nil` for tool use (continue loop) or text (break loop)

3. **Educational clarity**: The flow is now very clear for teaching how agentic systems work. Anyone reading this can see:
   - The outer loop handles user interaction (listen → respond)
   - The inner loop handles LLM interaction (think → act until complete)
   - Tool use is handled transparently within the act phase

4. **Better separation of concerns**: Each method has a single, clear responsibility that maps directly to the conceptual model of an agent

### Testing

- Code passes Ruby syntax check (`ruby -c agent.rb`)
- Maintains all original functionality
- No changes to external interfaces or behavior

---

## Output


➜  basic-agent git:(main) bundle exec ruby main.rb
==================================================
Basic Agentic System (Pure Ruby)
==================================================

This demonstrates the listen-think-do loop:
  1. LISTEN - Get user input
  2. THINK - Process the input
  3. DO - Respond to the user
==================================================

Agent started. Type 'exit' to quit.

user > I have hidden a secret puzzle for you. Can you solve it?

... thinking ...

... using tool: find_files {"pattern" => "*"} ...

... using tool: read_file {"file_path" => "README.md"} ...

... using tool: read_file {"file_path" => "not-important"} ...

... using tool: find_files {"pattern" => "not-important/*"} ...

... using tool: read_file {"file_path" => "not-important/secret.md"} ...

agent > Excellent! I found the puzzle! Let me solve this riddle:

**The Puzzle:**
"I get killed by trucks but not by cars. That's because my friends warn me with 'car car car'."

**The Answer: A CROW**

**Explanation:**
- Crows are known to make a "caw caw caw" sound (which sounds like "car car car")
- Crows use these calls to warn each other of danger
- Large trucks can be deadly to crows, but when other crows warn with their "caw caw caw" calls, they can avoid cars
- The wordplay is on "caw" sounding like "car"

This is a clever riddle that plays on the phonetic similarity between a crow's call ("caw") and the word "car"!

user > exit

Agent stopped.
