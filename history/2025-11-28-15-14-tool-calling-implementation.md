# Conversation: Implementing Tool Calling in Basic Agent

**Date:** 2025-11-28 15:14
**Topic:** Adding Anthropic API tool calling capabilities with find-files tool

---

## Understanding Anthropic Tool Calling Format

> **User:** Review the anthropic API docs about tool calling. https://platform.claude.com/docs/en/build-with-claude/tool-use  https://www.anthropic.com/engineering/advanced-tool-use ... what is the JSON format required to add tools to the context? List the required and optional fields.

**Assistant:** I fetched the Anthropic API documentation to understand the tool calling format. Here's what I found:

### Tool Definition Structure

Tools are defined in a `tools` array. Each tool object has the following fields:

**Required Fields:**
1. **`name`** (string) - Unique identifier for the tool (e.g., "get_weather")
2. **`description`** (string) - Explains what the tool does and when to use it
3. **`input_schema`** (object) - JSON Schema defining the tool's parameters with:
   - `type`: "object"
   - `properties`: Object mapping parameter names to their schemas
   - `required`: Array of required parameter names

**Optional Fields:**
1. **`cache_control`** - CacheControlEphemeral object for caching
2. **`strict`** (boolean) - Enable schema conformance for Structured Outputs

### Example Format

```json
{
  "tools": [
    {
      "name": "get_weather",
      "description": "Get the current weather in a given location",
      "input_schema": {
        "type": "object",
        "properties": {
          "location": {
            "type": "string",
            "description": "The city and state, e.g. San Francisco, CA"
          },
          "unit": {
            "type": "string",
            "enum": ["celsius", "fahrenheit"],
            "description": "Temperature unit preference"
          }
        },
        "required": ["location"]
      }
    }
  ]
}
```

**Key Points:**
- The `input_schema` follows standard JSON Schema format
- Parameter descriptions help Claude understand when and how to use each parameter
- The documentation emphasizes: "the more information that the model has about what the tool is and how to use it, the better it will perform"

---

## Adding the find-files Tool Definition

> **User:** Let's add a "find-files" tool to the @agent.rb that uses glob to find matching file names. You can copy the signature of your own glob tool.

**Assistant:** I'll add a "find-files" tool to the agent that uses glob to find matching file names.

**My reasoning:**
- We want to demonstrate tool calling in the agent
- A file-finding tool is a practical example that uses Ruby's `Dir.glob`
- This will show how to define tools in the Anthropic API format

**What I need to do:**
1. Define the tool in the proper JSON format (name, description, input_schema)
2. Add the tools array to the API request body
3. Implement the actual tool execution logic to handle tool use responses

### Changes Made

#### 1. Added `@tools` instance variable in `initialize` (agent.rb:16)

```ruby
def initialize
  @api_key = ENV['CLAUDE_API_KEY']
  raise "CLAUDE_API_KEY not found in environment" unless @api_key

  @conversation_history = []
  @tools = define_tools
end
```

#### 2. Added tools to the API request body (agent.rb:62)

```ruby
request.body = {
  model: MODEL,
  max_tokens: 1024,
  system: "You are a helpful but funny AI assistant...",
  messages: @conversation_history,
  tools: @tools
}.to_json
```

#### 3. Defined the `define_tools` method (agent.rb:47-68)

```ruby
def define_tools
  [
    {
      name: 'find_files',
      description: 'Find files matching a glob pattern. Supports patterns like "*.rb", "**/*.js", or "src/**/*.ts". Returns matching file paths.',
      input_schema: {
        type: 'object',
        properties: {
          pattern: {
            type: 'string',
            description: 'The glob pattern to match files against (e.g., "*.rb", "**/*.json")'
          },
          path: {
            type: 'string',
            description: 'The directory to search in. Defaults to current directory if not specified.'
          }
        },
        required: ['pattern']
      }
    }
  ]
end
```

### Tool Definition Structure
- **name**: `find_files` - the tool identifier
- **description**: Explains what the tool does and provides examples
- **input_schema**: JSON Schema object with:
  - **pattern** (required): The glob pattern to search for
  - **path** (optional): Directory to search in (defaults to current if not provided)

This follows the exact format from the Anthropic API docs with all required fields (name, description, input_schema) and proper JSON Schema structure for the parameters.

---

## Implementing the Full Tool Execution Loop

> **User:** Yes please

**Assistant:** Great! Let me implement the full tool execution loop.

**My reasoning:**
- When Claude decides to use a tool, the API returns a response with `stop_reason: "tool_use"` and tool use blocks in the content
- We need to extract those tool calls, execute them, and send the results back to Claude
- This creates an agentic loop where Claude can use tools to accomplish tasks

### Implementation Steps

I created a task list to track the implementation:
1. Handle tool use responses from Claude
2. Implement the find_files tool execution logic
3. Create tool result response to send back to Claude
4. Update the main loop to handle tool use iterations
5. Update query_claude to return full response data

### Changes Made

#### 1. Updated Main Loop (agent.rb:28-36)

Changed from directly displaying response to processing through the tool loop:

```ruby
# Add user message to conversation history
@conversation_history << { role: 'user', content: user_input }

# 2. THINK - Query the LLM (and handle tool use loop)
puts "\n... thinking ...\n\n"
final_response = process_conversation

# 3. DO - Display the response
puts "agent > #{final_response}\n\n"
```

#### 2. Added `process_conversation` Method (agent.rb:44-75)

This is the heart of the agentic loop:

```ruby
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
          puts "... using tool: #{block['name']} ...\n\n"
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
```

#### 3. Added `execute_tool` Method (agent.rb:77-86)

Routes tool calls to the appropriate handler:

```ruby
def execute_tool(tool_name, input)
  case tool_name
  when 'find_files'
    find_files(input['pattern'], input['path'])
  else
    "Unknown tool: #{tool_name}"
  end
rescue StandardError => e
  "Error executing tool #{tool_name}: #{e.message}"
end
```

#### 4. Added `find_files` Method (agent.rb:88-97)

Implements the actual file search using Ruby's `Dir.glob`:

```ruby
def find_files(pattern, path = nil)
  search_path = path ? File.join(path, pattern) : pattern
  files = Dir.glob(search_path)

  if files.empty?
    "No files found matching pattern: #{pattern}"
  else
    "Found #{files.length} file(s):\n" + files.join("\n")
  end
end
```

#### 5. Updated `query_claude` Method (agent.rb:142-149)

Changed to return the full parsed response instead of just text:

```ruby
response = http.request(request)

if response.code == '200'
  JSON.parse(response.body)
else
  raise "API Error: #{response.code} - #{response.body}"
end
rescue StandardError => e
  raise "Error querying Claude: #{e.message}"
end
```

---

## How the Tool Execution Flow Works

The agent now implements a complete agentic loop:

```
User asks: "Find all Ruby files"
    ↓
Claude decides to use find_files tool
    ↓
Agent executes: Dir.glob("*.rb")
    ↓
Results sent back to Claude
    ↓
Claude uses results to formulate response
    ↓
User sees: "I found 3 Ruby files: agent.rb, main.rb, ..."
```

### Key Components:

1. **Tool Definition**: Defines what tools are available to Claude in the proper API format
2. **Process Loop**: Continuously queries Claude and handles tool use until a final response
3. **Tool Execution**: Actually runs the tool and captures results
4. **Tool Results**: Sends results back to Claude in the proper format with `tool_use_id`

The agent can now autonomously use tools to accomplish tasks! When Claude decides a tool is needed, it will:
- Request tool use with specific parameters
- The agent executes the tool
- Results are sent back to Claude
- Claude continues reasoning with the tool results
- Final response is delivered to the user

---

## Summary

Successfully implemented full tool calling capabilities in the basic Ruby agent:

**Key Achievements:**
- ✅ Researched and documented Anthropic tool calling API format
- ✅ Added `find_files` tool definition with proper JSON Schema
- ✅ Implemented agentic loop for handling tool use responses
- ✅ Created tool execution logic with error handling
- ✅ Updated conversation flow to support multi-turn tool use

**Technical Details:**
- Tools are defined using the required fields: `name`, `description`, `input_schema`
- The `process_conversation` loop handles `tool_use` stop reasons
- Tool results are sent back with proper `tool_use_id` for tracking
- The agent can now autonomously decide when to use tools and process their results

**Files Modified:**
- `/Users/davekinkead/Projects/basic-agent/agent.rb` - Full tool calling implementation

The agent now demonstrates a true agentic pattern where Claude can autonomously use tools to accomplish tasks rather than just generating text responses.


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

user > how many files in this dir have the word gem in them?

... thinking ...

... using tool: find_files ...

agent > There are **2 files** in this directory that have the word "gem" in them:
1. Gemfile
2. Gemfile.lock

Looks like you've got yourself a Ruby project there! Those are the classic gem configuration files that Ruby uses for dependency management. 💎

user > exit

Agent stopped.
