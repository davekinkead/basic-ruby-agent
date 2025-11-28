# Conversation: Basic Agentic Loop Implementation

**Date:** 2025-11-28
**Topic:** Designing and implementing a basic tool-based agentic assistant in Ruby

---

## Initial Request

**User:**
> I am building a tool-based agentic assistant from scratch written in pure ruby. When run, it should listen for instructions, determine the user's intent, access suitable tools, and carry out instructions. What are some ways to design this system. Remember - keep it very basic!

**Assistant:**

I'll walk through a few simple design approaches for a basic agentic assistant in Ruby, from simplest to slightly more sophisticated.

### 1. Simple Loop Pattern (Recommended for starting)

The most straightforward approach:

```
Loop:
  1. Get user input
  2. Determine intent (keyword matching or simple patterns)
  3. Select appropriate tool
  4. Execute tool with parameters
  5. Return result
```

**Why this works**: It's linear, easy to understand, and you can build it incrementally.

**Example structure**:
- `Agent` class with a `run` loop
- `Tools` module/directory with each tool as a class
- Simple pattern matching for intent (e.g., "search for X" → SearchTool)

### 2. Tool Registry Pattern

Slightly more extensible:

```ruby
# Each tool registers itself with capabilities
ToolRegistry.register(SearchTool, triggers: ['search', 'find'])
ToolRegistry.register(CalculatorTool, triggers: ['calculate', 'compute'])

# Agent asks registry which tool can handle the input
tool = ToolRegistry.find_tool_for(user_input)
tool.execute(user_input)
```

**Why this works**: Adding new tools doesn't require modifying the agent core.

### 3. State Machine Approach

If you want to handle multi-turn interactions:

```
States: LISTENING → THINKING → ACTING → RESPONDING
         ↑                                    ↓
         └────────────────────────────────────┘
```

**Why this works**: Better for conversations that require context or follow-up questions.

### My Recommendation for "Very Basic"

**Start with approach #1 (Simple Loop) combined with a basic tool interface:**

```ruby
class Agent
  def initialize(tools)
    @tools = tools  # Array of tool objects
  end

  def run
    loop do
      user_input = gets.chomp

      # Find matching tool
      tool = @tools.find { |t| t.can_handle?(user_input) }

      # Execute and respond
      result = tool.execute(user_input)
      puts result
    end
  end
end

class Tool
  def can_handle?(input)
    # Override in subclasses
  end

  def execute(input)
    # Override in subclasses
  end
end
```

**Reasoning**: This gives you:
- Clear separation between agent (orchestrator) and tools (actions)
- Easy to test each component
- Simple enough to understand the flow
- Room to grow (add intent parsing, LLM calls, etc.)

---

## Adding LLM Integration

**User:**
> Nice ideas but I forgot to add that we will be using an LLM to determine intent and function-call/use-tools. What would the basic list-thing-do loop + LLM look like

**Assistant:**

Great question! Here's what the **Listen-Think-Do loop with LLM** looks like:

### Basic Agentic Loop with LLM

```
1. LISTEN: Get user input
2. THINK: Send to LLM with available tools
3. LLM decides: Text response OR Tool call?

   If TEXT → Return to user → Loop

   If TOOL CALL:
     4. DO: Execute the tool
     5. THINK AGAIN: Send tool result back to LLM
     6. LLM formulates final response
     7. Return to user → Loop
```

**Reasoning**: The LLM acts as the "brain" that decides whether it can answer directly or needs to use a tool.

### Simple Ruby Structure

```ruby
class Agent
  def initialize(llm_client, tools)
    @llm = llm_client
    @tools = tools
    @conversation_history = []
  end

  def run
    loop do
      # 1. LISTEN
      user_input = gets.chomp
      @conversation_history << { role: 'user', content: user_input }

      # 2. THINK (send to LLM with tool definitions)
      response = @llm.chat(
        messages: @conversation_history,
        tools: @tools.map(&:definition)  # Tool schemas
      )

      # 3. Did LLM want to use a tool?
      if response.tool_calls?
        # 4. DO (execute tool)
        tool_results = execute_tools(response.tool_calls)

        # 5. THINK AGAIN (send results back to LLM)
        @conversation_history << { role: 'assistant', tool_calls: response.tool_calls }
        @conversation_history << { role: 'tool', content: tool_results }

        response = @llm.chat(
          messages: @conversation_history,
          tools: @tools.map(&:definition)
        )
      end

      # 6. Show final response
      @conversation_history << { role: 'assistant', content: response.content }
      puts response.content
    end
  end

  def execute_tools(tool_calls)
    tool_calls.map do |call|
      tool = @tools.find { |t| t.name == call.name }
      tool.execute(call.arguments)
    end
  end
end
```

### Key Concepts

**Tool Definition**: Each tool provides a schema to the LLM:

```ruby
class SearchTool
  def definition
    {
      name: 'search',
      description: 'Search the web for information',
      parameters: {
        type: 'object',
        properties: {
          query: { type: 'string', description: 'Search query' }
        },
        required: ['query']
      }
    }
  end

  def execute(args)
    # Actually perform search
    "Results for: #{args['query']}"
  end
end
```

**Reasoning**: The LLM needs to know what tools exist and how to call them (function calling).

### The Multi-Turn Tool Call Loop

Sometimes the LLM might need **multiple tools**:

```
User: "What's the weather in Paris and convert 20°C to Fahrenheit?"

→ LLM calls weather_tool(location: "Paris")
→ Execute → Returns "20°C"
→ LLM calls convert_temp_tool(temp: 20, from: "C", to: "F")
→ Execute → Returns "68°F"
→ LLM responds: "It's 20°C (68°F) in Paris"
```

Your loop should handle this by continuing to execute tools until the LLM gives a text response.

### Which LLM API?

For Ruby, you'd typically use:
- **Anthropic Claude** (via `anthropic` gem) - has good tool calling
- **OpenAI GPT** (via `ruby-openai` gem)
- **Open source via HTTP** (Ollama, etc.)

---

## Implementation Request

**User:**
> Great. Implement this but mock out the LLM call as we'll talk about this more. Also, save this conversation output in /history/YYYY-MM-DD-HH-MM-short-task-summary.md

**Assistant:**

Implemented a complete basic agentic system with the following components:

### Files Created

1. **`agent.rb`** - Main Agent class with listen-think-do loop
   - Manages conversation history
   - Orchestrates LLM calls and tool execution
   - Handles multi-turn tool calling

2. **`tool.rb`** - Base Tool class
   - Defines interface for all tools
   - `definition()` - Returns tool schema
   - `execute(arguments)` - Executes the tool

3. **`tools/calculator_tool.rb`** - Calculator tool
   - Supports add, subtract, multiply, divide operations
   - Takes operation name and two numbers as parameters

4. **`tools/search_tool.rb`** - Mock search tool
   - Simulates web search with canned responses
   - Returns different results based on query keywords

5. **`mock_llm.rb`** - Mock LLM client
   - Simulates LLM behavior without API calls
   - Basic keyword detection for intent
   - Decides when to use tools vs. text responses
   - Formats tool results into natural language

6. **`main.rb`** - Entry point
   - Initializes all components
   - Starts the agent loop
   - Provides usage examples

7. **`README.md`** - Documentation
   - Architecture diagram
   - Usage instructions
   - Example interactions

### How to Run

```bash
ruby main.rb
# or
./main.rb
```

### Example Interaction

```
You: calculate 15 + 25

[Agent is thinking...]
[Agent wants to use tools: calculator]
  → Executing calculator with {"operation"=>"add", "a"=>15, "b"=>25}
  → Result: 40.0
[Agent processing tool results...]

Agent: Based on the results: 40.0
```

### Architecture

The system follows the listen-think-do loop:

1. **LISTEN** - Gets user input
2. **THINK** - Mock LLM analyzes input and decides action
3. **DO** - Executes tools if LLM requested them
4. **THINK AGAIN** - LLM processes tool results
5. **RESPOND** - Returns final answer to user

### Next Steps

When ready to add a real LLM:
- Replace `MockLLM` with actual LLM client (Anthropic, OpenAI)
- Add proper error handling
- Enhance tool schemas
- Add more sophisticated tools
- Implement better conversation memory

---

## Summary

This conversation covered:
1. Basic design patterns for agentic systems
2. Integration of LLM into the listen-think-do loop
3. Complete implementation with mocked LLM
4. Working example with calculator and search tools

The implementation demonstrates core agentic concepts while remaining simple and extensible.
