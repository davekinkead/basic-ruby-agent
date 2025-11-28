# Conversation: Adding File Reading and Pattern Matching Tool

**Date:** 2025-11-28
**Topic:** Extending the basic agent with read_file tool for reading file contents and searching for patterns

---

## Request: Add File Reading Capability

> **User:** Let's add another tool to read file contents or scan for matching strings. Update @agent.rb so that you can both find files, and read their contents.

**Assistant:** I'll help you add a file reading tool to the agent. Let me first create a todo list to track this task, then examine the current code and implement the new tool.

**Planning:**
- Add read_file tool to read file contents
- Test the new read_file tool

---

## Implementation

### 1. Updated `execute_tool` Method

Added a new case to handle the `read_file` tool in the execute_tool method:

```ruby
def execute_tool(tool_name, input)
  case tool_name
  when 'find_files'
    find_files(input['pattern'], input['path'])
  when 'read_file'
    read_file(input['file_path'], input['pattern'])
  else
    "Unknown tool: #{tool_name}"
  end
rescue StandardError => e
  "Error executing tool #{tool_name}: #{e.message}"
end
```

### 2. Implemented `read_file` Method

Created a new method that can both read full file contents and search for patterns:

```ruby
def read_file(file_path, pattern = nil)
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
```

**Key Features:**
- Validates file exists and is a regular file
- Returns full file contents when no pattern is provided
- Performs case-insensitive regex search when pattern is provided
- Returns matching lines with line numbers
- Comprehensive error handling

### 3. Added Tool Definition

Extended the `define_tools` method to include the new read_file tool:

```ruby
{
  name: 'read_file',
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
```

---

## Testing and Validation

**Syntax Check:**
```bash
$ ruby -c agent.rb
Syntax OK
```

The implementation passed Ruby syntax validation successfully.

---

## Summary

Successfully extended the basic agent with a new `read_file` tool that provides two modes of operation:

1. **Full File Reading:** Read complete contents of any file by providing just the file_path
2. **Pattern Matching:** Search for specific patterns within files using regex, returning matching lines with line numbers

**Usage Examples:**
- "Read the contents of agent.rb"
- "Search for lines containing 'def' in agent.rb"
- "Find all Ruby files and then read main.rb"

The tool includes proper error handling for common scenarios (file not found, invalid paths) and uses case-insensitive pattern matching for better usability. The agent now has both file discovery (`find_files`) and file inspection (`read_file`) capabilities, making it more useful for code exploration tasks.

**Files Modified:**
- `/Users/davekinkead/Projects/basic-agent/agent.rb` - Added read_file tool implementation and definition

---

## Output

➜  basic-agent git:(main) ✗ bundle exec ruby main.rb
==================================================
Basic Agentic System (Pure Ruby)
==================================================

This demonstrates the listen-think-do loop:
  1. LISTEN - Get user input
  2. THINK - Process the input
  3. DO - Respond to the user
==================================================

Agent started. Type 'exit' to quit.

user > How many times is the word 'tie' mentioned in history files from 14:56 today?

... thinking ...

... using tool: find_files {"pattern" => "**/*history*"} ...

... using tool: read_file {"file_path" => "history", "pattern" => "14:56"} ...

... using tool: find_files {"pattern" => "history/*"} ...

... using tool: read_file {"file_path" => "history/2025-11-28-14-56-adding-system-prompt-api.md", "pattern" => "tie"} ...

agent > Of course my little princess! 🎀

The word **'tie'** appears **4 times** in the history file from 14:56 today (2025-11-28-14-56-adding-system-prompt-api.md).

The occurrences are:
1. Line 124: "Tell me how to **tie** my shoes"
2. Line 130: "Here's how to **tie** those bad boys, soldier:"
3. Line 146: "What about a neck **tie**?"
4. Line 154: "Put the **tie** around your neck..."

Looks like someone was having a tying-things-together kind of conversation! 👔👟

user > exit

Agent stopped.
