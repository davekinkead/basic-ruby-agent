# Conversation: Dependency Injection Refactoring for Agent System

**Date:** November 28, 2025
**Topic:** Refactoring the basic agent system to separate concerns using dependency injection, focusing on testability and clean architecture

---

## Initial Analysis: Planning for Tests and Refactoring

**User:**
> I want to tidy up and refactor the code as well as add some tests. Before editing any files however, I want you to think about what parts of the code are deterministic, what parts are non-deterministic, what parts should be tested, and what parts should be mocked.

**Assistant:**

The assistant analyzed the codebase structure (`agent.rb` and `main.rb`) and provided a comprehensive breakdown of deterministic vs non-deterministic components:

### Deterministic Parts (Should be tested):

1. **Tool Execution Logic** (`execute_tool` method at agent.rb:77-88)
   - Routing tool calls to correct handlers
   - Should test: correct routing, error handling for unknown tools

2. **File Finding** (`find_files` method at agent.rb:90-99)
   - Glob pattern matching
   - Should test: pattern matching, empty results, formatting
   - Should mock: File system (Dir.glob)

3. **File Reading** (`read_file` method at agent.rb:101-132)
   - File existence checks, pattern matching logic, line numbering
   - Should test: all branches (file exists/doesn't exist, with/without pattern)
   - Should mock: File system (File.exist?, File.file?, File.read)

4. **Tool Definitions** (`define_tools` method at agent.rb:134-173)
   - Static data structure
   - Should test: validates schema is correctly defined

5. **Response Processing** (`process_conversation` method at agent.rb:44-75)
   - Loop control logic, conversation history building, tool result aggregation
   - Should test: handling different stop reasons, tool use loop, text extraction
   - Should mock: API calls (query_claude)

### Non-Deterministic Parts (Should be mocked in tests):

1. **API Communication** (`query_claude` method at agent.rb:175-202)
   - Makes HTTP requests to Anthropic API
   - Should mock: All HTTP interactions
   - Could test: Request formatting, header setup, error handling

2. **User Input** (`run` method at agent.rb:19-40)
   - Gets user input from STDIN
   - Should mock: STDIN/STDOUT for integration tests

3. **File System State**
   - Should mock: All file system operations

### Refactoring Opportunities:

1. **Extract API Client** - Separate HTTP communication from agent logic
2. **Extract File Tools** - Move find_files and read_file to separate Tools class
3. **Dependency Injection** - Allow injecting tools, API client for easier testing
4. **Configuration** - Extract constants to config object

---

## Refactoring Part 1: Logger Injection

**User:**
> Lets start with separating logic from infrastructure ... how could we inject some logging tool into @agent.rb to handle all the puts and prints?

**Assistant:**

Proposed three approaches for injecting logging:

### Option 1: Simple Logger Injection (Minimal Change)
```ruby
class Logger
  def info(message)
    puts message
  end

  def prompt(message)
    print message
  end
end
```

### Option 2: Observer Pattern (More Flexible)
Event handler pattern with methods like `on_agent_started`, `on_prompt_user`, etc.

### Option 3: Output Adapter (Middle Ground)
```ruby
class ConsoleAdapter
  def write(message)
    puts message
  end

  def read_line(prompt = nil)
    print prompt if prompt
    gets.chomp
  end
end
```

**Recommendation:** Option 1 for simplicity and clarity in an educational project.

**User:**
> Let's go with option 1 as it is the simplest.

**Assistant:**

Implemented Option 1 with the following steps:

### 1. Created `logger.rb`:
```ruby
# Simple logger for handling output operations
class Logger
  def info(message)
    puts message
  end

  def prompt(message)
    print message
  end

  def blank_line
    puts
  end
end
```

### 2. Refactored `agent.rb`:
- Added `require_relative 'logger'`
- Modified constructor: `def initialize(logger: Logger.new)`
- Replaced all `puts` with `@logger.info`
- Replaced all `print` with `@logger.prompt`
- Replaced standalone `puts` with `@logger.blank_line`

Example changes:
```ruby
# Before
puts "Agent started. Type 'exit' to quit.\n\n"
print "user > "

# After
@logger.info "Agent started. Type 'exit' to quit."
@logger.blank_line
@logger.prompt "user > "
```

### 3. Updated `main.rb`:
```ruby
logger = Logger.new
agent = Agent.new(logger: logger)
```

### Benefits for Testing:
- Mock the logger in tests by passing a test double
- Capture output without dealing with STDOUT
- Test business logic separately from presentation
- Create different loggers (file, silent, test) without changing Agent code

Example test usage:
```ruby
mock_logger = double('logger')
allow(mock_logger).to receive(:info)
allow(mock_logger).to receive(:prompt)
agent = Agent.new(logger: mock_logger)
```

---

## Refactoring Part 2: LLM Client Injection

**User:**
> Next I think we should extract the LLM interaction and inject it into @agent.rb. The LLM class should encapsulate the LLM query but not processing the response. What could this look like?

**Assistant:**

Proposed design for extracting LLM client:

### What the LLM Client SHOULD handle:
1. HTTP communication - Building and sending requests
2. Authentication - Managing API keys
3. Request formatting - Converting Ruby data to JSON
4. Response parsing - Converting JSON to Ruby hash
5. Network error handling - HTTP errors, timeouts
6. Configuration - API URL, version, model

### What the LLM Client SHOULD NOT handle:
1. Conversation history - Agent's responsibility
2. Tool definitions - Agent defines tools
3. Tool execution - Agent executes tools
4. Response interpretation - Agent decides what to do with stop_reason
5. Business logic - Agent orchestrates conversation flow

### Proposed Options:

**Option A: Single Query Method (Recommended)**
```ruby
class LLMClient
  def query(messages:, tools:, system: nil, max_tokens: 1024)
    # Returns the full API response hash
  end
end
```

**Option B: Builder Pattern** - More complex, probably overkill

**Option C: Configuration Object** - Less explicit, harder to use

**Recommendation:** Option A for simplicity and clarity.

**User:**
> Agree but the API key should be provided when llm_client is initialized, not in the Agent. Implement option 1 with these changes.

**Assistant:**

Implemented LLM Client extraction with proper API key handling:

### 1. Created `llm_client.rb`:
```ruby
require 'net/http'
require 'json'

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
```

### 2. Refactored `agent.rb`:
**Before:**
```ruby
def initialize(logger: Logger.new)
  @api_key = ENV['CLAUDE_API_KEY']
  raise "CLAUDE_API_KEY not found in environment" unless @api_key
  # ... HTTP code in query_claude method
end
```

**After:**
```ruby
def initialize(logger: Logger.new, llm_client:)
  @logger = logger
  @llm_client = llm_client
  @conversation_history = []
  @tools = define_tools
  @system_prompt = "You are a helpful but funny AI assistant..."
end

def query_claude
  @llm_client.query(
    messages: @conversation_history,
    tools: @tools,
    system: @system_prompt,
    max_tokens: 1024
  )
end
```

**Removed from agent.rb:**
- All HTTP code (Net::HTTP, URI handling)
- API constants (ANTHROPIC_API_URL, ANTHROPIC_VERSION, MODEL)
- API key management
- Request/response formatting logic

### 3. Updated `main.rb`:
```ruby
require 'dotenv/load'
require_relative 'agent'
require_relative 'logger'
require_relative 'llm_client'

logger = Logger.new

# ... banner output ...

# Create dependencies
api_key = ENV['CLAUDE_API_KEY']
raise "CLAUDE_API_KEY not found in environment" unless api_key

llm_client = LLMClient.new(api_key: api_key)

# Create and run the agent
agent = Agent.new(logger: logger, llm_client: llm_client)
agent.run
```

---

## Summary

### Key Accomplishments:

1. **Logger Injection**
   - Created simple `Logger` class with `info`, `prompt`, and `blank_line` methods
   - Removed all direct `puts`/`print` calls from Agent
   - Agent now accepts logger via dependency injection

2. **LLM Client Extraction**
   - Created `LLMClient` class handling all HTTP communication
   - Moved API key management out of Agent
   - Moved system prompt to Agent as instance variable
   - Simplified `query_claude` to simple delegation
   - Agent no longer knows about HTTP, API URLs, or authentication

### Architecture Benefits:

1. **Separation of Concerns:**
   - `Logger` = Presentation/Output
   - `LLMClient` = Infrastructure/API Communication
   - `Agent` = Business Logic/Orchestration

2. **Testability:**
   - Easy to mock both logger and LLM client
   - Can test Agent logic without network calls
   - Can test without STDOUT pollution

3. **Flexibility:**
   - Can swap different LLM providers
   - Can create different loggers (file, silent, colored)
   - Can test with fake/stub implementations

4. **Clean Code:**
   - Each class has single responsibility
   - Dependencies are explicit (constructor injection)
   - API key only lives where needed

### Example Test Setup:

```ruby
# Mock both dependencies
mock_logger = double('logger')
allow(mock_logger).to receive(:info)
allow(mock_logger).to receive(:prompt)
allow(mock_logger).to receive(:blank_line)

mock_llm = double('llm_client')
allow(mock_llm).to receive(:query).and_return({
  'content' => [{'type' => 'text', 'text' => 'Hello!'}],
  'stop_reason' => 'end_turn'
})

# Test Agent without any I/O or network calls
agent = Agent.new(logger: mock_logger, llm_client: mock_llm)
```

### Next Steps:

Potential further refactoring:
- Extract file tools into separate `ToolRegistry` or `FileTools` class
- Add configuration object for system prompt and other settings
- Write unit tests for each component
- Write integration tests for the full system
