# Conversation: Tool Extraction and DSL Implementation

**Date:** 2025-11-28
**Topic:** Refactoring agent.rb to extract tool definitions into separate classes with dependency injection and implementing a declarative DSL for tool definitions

---

## Initial Discussion: Refactoring Options

> **User:** I want to refactor @agent.rb by extracting tool definitions. What could this look like?

**Assistant:** Looking at your `agent.rb` file, I can see that tool definitions are currently embedded in the `define_tools` method (lines 135-174), and tool execution logic is in the `execute_tool` method (lines 78-89).

### Current Structure

Right now, you have:
- **Tool definitions** (schema/metadata) in `define_tools`
- **Tool implementations** (actual logic) scattered in methods like `find_files` and `read_file`
- **Tool execution dispatch** in `execute_tool` using a case statement

### Proposed Refactoring Options

**Option 1: Single Tool Registry Class**

Create a `ToolRegistry` class that encapsulates both definitions and implementations:

```ruby
# tool_registry.rb
class ToolRegistry
  def self.all
    [
      FindFilesTool.new,
      ReadFileTool.new
    ]
  end

  def self.definitions
    all.map(&:definition)
  end

  def self.execute(tool_name, input)
    tool = all.find { |t| t.name == tool_name }
    tool ? tool.execute(input) : "Unknown tool: #{tool_name}"
  end
end

# Base tool class
class Tool
  def name
    raise NotImplementedError
  end

  def definition
    raise NotImplementedError
  end

  def execute(input)
    raise NotImplementedError
  end
end
```

Then each tool becomes its own class:

```ruby
# tools/find_files_tool.rb
class FindFilesTool < Tool
  def name
    'find_files'
  end

  def definition
    {
      name: name,
      description: 'Find files matching a glob pattern...',
      input_schema: {
        # ... schema here
      }
    }
  end

  def execute(input)
    # Implementation from current find_files method
  end
end
```

**Option 2: Separate Tools Directory**

Keep it simpler with a `tools/` directory containing individual tool files, each self-contained.

### Benefits of Refactoring

1. **Separation of concerns** - Each tool is self-contained
2. **Easier to add new tools** - Just create a new tool class
3. **Better testability** - Each tool can be tested independently
4. **Clearer structure** - Tool definition and implementation are co-located

I recommended **Option 1** as it provides a clean abstraction while keeping the codebase simple and Ruby-like.

---

## Implementation Decision

> **User:** Let's put them in a /tools directory with a BaseTool class. Let's inject specific tools (all for now) into @agent.rb from @main.rb

**Assistant:** Great! I'll implement this refactoring step by step. I'll create a `BaseTool` class, extract the individual tools into a `/tools` directory, and then inject them from `main.rb`.

---

## Implementation: Part 1 - BaseTool Class

Created `tools/base_tool.rb`:

```ruby
# Base class for all tools
# Tools encapsulate both their definition (schema) and implementation (execute logic)
class BaseTool
  # Returns the tool name
  def name
    raise NotImplementedError, "Subclasses must implement 'name'"
  end

  # Returns the tool definition hash (name, description, input_schema)
  def definition
    raise NotImplementedError, "Subclasses must implement 'definition'"
  end

  # Executes the tool with the given input
  def execute(input)
    raise NotImplementedError, "Subclasses must implement 'execute'"
  end
end
```

**Reasoning:** This provides a clear interface contract that all tool classes must implement. The three methods (`name`, `definition`, `execute`) encapsulate everything needed for a tool to work with both the agent and Claude's API.

---

## Implementation: Part 2 - Individual Tool Classes

### FindFilesTool

Created `tools/find_files_tool.rb`:

```ruby
require_relative 'base_tool'

# Tool for finding files matching a glob pattern
class FindFilesTool < BaseTool
  def name
    'find_files'
  end

  def definition
    {
      name: name,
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
  end

  def execute(input)
    pattern = input['pattern']
    path = input['path']

    search_path = path ? File.join(path, pattern) : pattern
    files = Dir.glob(search_path)

    if files.empty?
      "No files found matching pattern: #{pattern}"
    else
      "Found #{files.length} file(s):\n" + files.join("\n")
    end
  rescue StandardError => e
    "Error finding files: #{e.message}"
  end
end
```

### ReadFileTool

Created `tools/read_file_tool.rb`:

```ruby
require_relative 'base_tool'

# Tool for reading file contents with optional pattern matching
class ReadFileTool < BaseTool
  def name
    'read_file'
  end

  def definition
    {
      name: name,
      description: 'Read the contents of a file, or search for lines matching a pattern within the file. Returns either full file contents or matching lines with line numbers.',
      input_schema: {
        type: 'object',
        properties: {
          file_path: {
            type: 'string',
            description: 'The path to the file to read'
          },
          pattern: {
            type: 'string',
            description: 'Optional regex pattern to search for within the file. If provided, only matching lines will be returned with their line numbers. Search is case-insensitive.'
          }
        },
        required: ['file_path']
      }
    }
  end

  def execute(input)
    file_path = input['file_path']
    pattern = input['pattern']

    unless File.exist?(file_path)
      return "File not found: #{file_path}"
    end

    unless File.file?(file_path)
      return "Path is not a file: #{file_path}"
    end

    content = File.read(file_path)

    if pattern
      # Search for matching lines
      matching_lines = []
      content.each_line.with_index(1) do |line, line_number|
        if line.match?(Regexp.new(pattern, Regexp::IGNORECASE))
          matching_lines << "#{line_number}: #{line.chomp}"
        end
      end

      if matching_lines.empty?
        "No lines matching pattern '#{pattern}' found in #{file_path}"
      else
        "Found #{matching_lines.length} matching line(s) in #{file_path}:\n" + matching_lines.join("\n")
      end
    else
      # Return full file contents
      "Contents of #{file_path}:\n#{content}"
    end
  rescue StandardError => e
    "Error reading file: #{e.message}"
  end
end
```

**Reasoning:** Each tool is now completely self-contained. The schema definition and implementation logic live together, making it easy to understand what each tool does and how it works.

---

## Implementation: Part 3 - Refactoring Agent Class

Updated `agent.rb` to accept tools via dependency injection:

### Changed Constructor (line 6):
```ruby
def initialize(logger: Logger.new, llm_client:, tools: [])
  @logger = logger
  @llm_client = llm_client
  @tools = tools
  @conversation_history = []
  @system_prompt = "You are a helpful but funny AI assistant. Alternatively address the use with 'sir yes sir!' and 'of course my little princess' when you are asked to do something."
end
```

### Updated execute_tool Method (lines 78-88):
```ruby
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
```

### Updated query_claude Method (lines 90-99):
```ruby
def query_claude
  tool_definitions = @tools.map(&:definition)

  @llm_client.query(
    messages: @conversation_history,
    tools: tool_definitions,
    system: @system_prompt,
    max_tokens: 1024
  )
end
```

### Removed Methods:
- `find_files` (was lines 90-100)
- `read_file` (was lines 102-133)
- `define_tools` (was lines 135-174)

**Reasoning:** The agent no longer needs to know about specific tools. It only needs to know how to work with the BaseTool interface. This follows the Dependency Inversion Principle - the agent depends on abstractions (BaseTool) rather than concrete implementations.

---

## Implementation: Part 4 - Dependency Injection in main.rb

Updated `main.rb` to create and inject tools:

```ruby
#!/usr/bin/env ruby

# Main entry point for the basic agent system

require 'dotenv/load'
require_relative 'agent'
require_relative 'logger'
require_relative 'llm_client'
require_relative 'tools/find_files_tool'
require_relative 'tools/read_file_tool'

logger = Logger.new

logger.info "="*50
logger.info "Basic Agentic System (Pure Ruby)"
logger.info "="*50
logger.info "\nThis demonstrates the listen-think-do loop:"
logger.info "  1. LISTEN - Get user input"
logger.info "  2. THINK - Process the input"
logger.info "  3. DO - Respond to the user"
logger.info "="*50
logger.blank_line

# Create dependencies
api_key = ENV['CLAUDE_API_KEY']
raise "CLAUDE_API_KEY not found in environment" unless api_key

llm_client = LLMClient.new(api_key: api_key)

# Create tools
tools = [
  FindFilesTool.new,
  ReadFileTool.new
]

# Create and run the agent
agent = Agent.new(logger: logger, llm_client: llm_client, tools: tools)
agent.run
```

**Reasoning:** The main.rb file now acts as the composition root, where all dependencies are created and wired together. This makes it easy to see what tools are available and to add or remove tools as needed.

---

## Testing Phase 1

Verified the refactoring with syntax checks:
```bash
ruby -c agent.rb        # Syntax OK
ruby -c main.rb         # Syntax OK
ruby -c tools/base_tool.rb           # Syntax OK
ruby -c tools/find_files_tool.rb     # Syntax OK
ruby -c tools/read_file_tool.rb      # Syntax OK
```

Tested the agent:
```bash
timeout 5 ruby main.rb <<< "exit"
# Output confirmed agent starts and stops correctly
```

### First Refactoring Summary

**New Structure:**
```
/tools/
├── base_tool.rb          # Base class defining the tool interface
├── find_files_tool.rb    # File finding functionality
└── read_file_tool.rb     # File reading functionality
```

**Benefits Achieved:**
- Separation of Concerns: Each tool is isolated in its own file
- Easy to Extend: Adding a new tool is as simple as creating a new class that extends BaseTool
- Dependency Injection: The agent doesn't know about specific tools, making it more flexible
- Testability: Each tool can be tested independently
- Co-location: Tool schema and implementation live together

---

## DSL Enhancement Request

> **User:** Can we update @tools/base_tool.rb so that it exposes a nice DSL for child classes... I'd like the child class to be able to declare something like:
> ```ruby
> class FindFilesTool < BaseTool
>   name "find_files"
>   description "A tool for ....
> ```

**Assistant:** Great idea! I'll create a nice DSL for the BaseTool class that will make child classes much cleaner and more declarative.

---

## Implementation: DSL in BaseTool

Updated `tools/base_tool.rb` with DSL capabilities:

```ruby
# Base class for all tools
# Tools encapsulate both their definition (schema) and implementation (execute logic)
# Provides a DSL for declaratively defining tools
class BaseTool
  class << self
    # DSL method to set the tool name
    def tool_name(name = nil)
      if name
        @tool_name = name
      else
        @tool_name
      end
    end

    # DSL method to set the tool description
    def tool_description(desc = nil)
      if desc
        @tool_description = desc
      else
        @tool_description
      end
    end

    # DSL method to define input properties
    def input_property(name, type:, description:, required: false)
      @input_properties ||= {}
      @required_properties ||= []

      @input_properties[name] = {
        type: type,
        description: description
      }

      @required_properties << name.to_s if required
    end

    # Accessor for input properties
    def input_properties
      @input_properties || {}
    end

    # Accessor for required properties
    def required_properties
      @required_properties || []
    end
  end

  # Instance method: Returns the tool name
  def name
    self.class.tool_name
  end

  # Instance method: Returns the tool definition hash
  def definition
    {
      name: name,
      description: self.class.tool_description,
      input_schema: {
        type: 'object',
        properties: self.class.input_properties.transform_keys(&:to_s),
        required: self.class.required_properties
      }
    }
  end

  # Instance method: Executes the tool (must be implemented by subclasses)
  def execute(input)
    raise NotImplementedError, "Subclasses must implement 'execute'"
  end
end
```

**Reasoning:** The DSL uses class-level instance variables and class methods to store metadata declaratively. This allows child classes to use a clean, configuration-style syntax. The `class << self` block creates singleton methods on the class itself, which are called during class definition time.

---

## Implementation: Refactoring FindFilesTool with DSL

Updated `tools/find_files_tool.rb`:

```ruby
require_relative 'base_tool'

# Tool for finding files matching a glob pattern
class FindFilesTool < BaseTool
  tool_name 'find_files'
  tool_description 'Find files matching a glob pattern. Supports patterns like "*.rb", "**/*.js", or "src/**/*.ts". Returns matching file paths.'

  input_property :pattern,
    type: 'string',
    description: 'The glob pattern to match files against (e.g., "*.rb", "**/*.json")',
    required: true

  input_property :path,
    type: 'string',
    description: 'The directory to search in. Defaults to current directory if not specified.'

  def execute(input)
    pattern = input['pattern']
    path = input['path']

    search_path = path ? File.join(path, pattern) : pattern
    files = Dir.glob(search_path)

    if files.empty?
      "No files found matching pattern: #{pattern}"
    else
      "Found #{files.length} file(s):\n" + files.join("\n")
    end
  rescue StandardError => e
    "Error finding files: #{e.message}"
  end
end
```

**Reasoning:** The DSL eliminates the need for the `name` and `definition` methods. The tool definition is now declarative and reads like configuration. Each input property is clearly defined with its type, description, and whether it's required.

---

## Implementation: Refactoring ReadFileTool with DSL

Updated `tools/read_file_tool.rb`:

```ruby
require_relative 'base_tool'

# Tool for reading file contents with optional pattern matching
class ReadFileTool < BaseTool
  tool_name 'read_file'
  tool_description 'Read the contents of a file, or search for lines matching a pattern within the file. Returns either full file contents or matching lines with line numbers.'

  input_property :file_path,
    type: 'string',
    description: 'The path to the file to read',
    required: true

  input_property :pattern,
    type: 'string',
    description: 'Optional regex pattern to search for within the file. If provided, only matching lines will be returned with their line numbers. Search is case-insensitive.'

  def execute(input)
    file_path = input['file_path']
    pattern = input['pattern']

    unless File.exist?(file_path)
      return "File not found: #{file_path}"
    end

    unless File.file?(file_path)
      return "Path is not a file: #{file_path}"
    end

    content = File.read(file_path)

    if pattern
      # Search for matching lines
      matching_lines = []
      content.each_line.with_index(1) do |line, line_number|
        if line.match?(Regexp.new(pattern, Regexp::IGNORECASE))
          matching_lines << "#{line_number}: #{line.chomp}"
        end
      end

      if matching_lines.empty?
        "No lines matching pattern '#{pattern}' found in #{file_path}"
      else
        "Found #{matching_lines.length} matching line(s) in #{file_path}:\n" + matching_lines.join("\n")
      end
    else
      # Return full file contents
      "Contents of #{file_path}:\n#{content}"
    end
  rescue StandardError => e
    "Error reading file: #{e.message}"
  end
end
```

---

## Testing Phase 2: DSL Verification

### Syntax Checks
```bash
ruby -c tools/base_tool.rb           # Syntax OK
ruby -c tools/find_files_tool.rb     # Syntax OK
ruby -c tools/read_file_tool.rb      # Syntax OK
```

### Comprehensive DSL Test

Created test script to verify DSL functionality:

```ruby
require_relative '/Users/davekinkead/Projects/basic-agent/tools/find_files_tool'
require_relative '/Users/davekinkead/Projects/basic-agent/tools/read_file_tool'
require 'json'

# Test FindFilesTool
puts "Testing FindFilesTool:"
find_tool = FindFilesTool.new
puts "Name: #{find_tool.name}"
puts "Definition:"
puts JSON.pretty_generate(find_tool.definition)

# Test ReadFileTool
puts "Testing ReadFileTool:"
read_tool = ReadFileTool.new
puts "Name: #{read_tool.name}"
puts "Definition:"
puts JSON.pretty_generate(read_tool.definition)

# Test execution
puts "Testing execution:"
result = find_tool.execute({'pattern' => '*.rb'})
puts "Find *.rb files:"
puts result
```

### Test Results

```json
{
  "name": "find_files",
  "description": "Find files matching a glob pattern. Supports patterns like \"*.rb\", \"**/*.js\", or \"src/**/*.ts\". Returns matching file paths.",
  "input_schema": {
    "type": "object",
    "properties": {
      "pattern": {
        "type": "string",
        "description": "The glob pattern to match files against (e.g., \"*.rb\", \"**/*.json\")"
      },
      "path": {
        "type": "string",
        "description": "The directory to search in. Defaults to current directory if not specified."
      }
    },
    "required": [
      "pattern"
    ]
  }
}
```

Execution test:
```
Find *.rb files:
Found 4 file(s):
agent.rb
llm_client.rb
logger.rb
main.rb
```

### Full Integration Test
```bash
timeout 5 ruby main.rb <<< "exit"
# Successfully starts and stops
```

---

## Final Summary

### What We Accomplished

1. **Tool Extraction**: Moved tool definitions and implementations from `agent.rb` into separate, self-contained classes in the `/tools` directory.

2. **Dependency Injection**: Modified the `Agent` class to accept tools as constructor parameters, removing hard-coded dependencies.

3. **DSL Implementation**: Created a declarative DSL that allows tool classes to define their schemas using a clean, configuration-style syntax.

### Final Architecture

**File Structure:**
```
/tools/
├── base_tool.rb          # Base class with DSL implementation
├── find_files_tool.rb    # File finding tool (using DSL)
└── read_file_tool.rb     # File reading tool (using DSL)

agent.rb                  # Agent with injected tools
main.rb                   # Composition root
```

**Key Classes:**

- **BaseTool**: Provides DSL methods (`tool_name`, `tool_description`, `input_property`) and automatically generates Claude API-compatible tool definitions
- **FindFilesTool**: Declaratively defined file finding tool
- **ReadFileTool**: Declaratively defined file reading tool
- **Agent**: Accepts any array of BaseTool-compliant tools via dependency injection

### Benefits Achieved

1. **Declarative & Clean**: Tool definitions read like configuration
2. **Less Boilerplate**: No need to manually build JSON schemas
3. **Type Safety**: Schema is automatically generated from declarations
4. **Easy to Read**: The intent is immediately clear
5. **Easy to Extend**: Adding new tools requires minimal code
6. **Separation of Concerns**: Each tool is completely isolated
7. **Testability**: Tools can be tested independently
8. **Flexibility**: Easy to add, remove, or modify tools without touching agent code

### How the DSL Works

The DSL uses **class-level instance variables** stored through **class methods**:

```ruby
tool_name 'find_files'  # Stores @tool_name at class level
```

Instance methods like `name` and `definition` read this metadata and automatically build the complete tool definition for Claude's API. This happens through Ruby's metaprogramming capabilities:

- `class << self` creates singleton methods on the class
- Methods called during class definition time set class instance variables
- Instance methods access these via `self.class.tool_name`
- The `definition` method builds the full schema from all declared properties

### Code Reduction

**Before DSL (per tool):**
- ~40 lines of boilerplate for schema definition
- Manual JSON structure building
- Repetitive pattern across all tools

**After DSL (per tool):**
- ~10 lines of declarative configuration
- Automatic schema generation
- Consistent, readable pattern

The refactoring successfully demonstrates clean architecture principles in Ruby while maintaining the simplicity needed for an educational agentic system.
