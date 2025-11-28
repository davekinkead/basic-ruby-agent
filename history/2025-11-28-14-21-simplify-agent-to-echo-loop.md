# Conversation: Simplifying Agent to Basic Echo Loop

**Date:** 2025-11-28
**Topic:** Stripping down the agentic system to a minimal listen-think-do loop

---

## Initial Request

**User:**
> The previous attempt to create an agentic assistant was too ambitious. Let's get rid of the tools and focus just on the listen-think-do loop. Strip it back to the bare minimum so that is just 1 - listens for input. 2 - puts " ... thinking ... ". 3 - Just repeats the message back to the use. Be sure to keep a nice cli UI with `user > USER-INPUT` and `agent > AGENT-RESPONSE`.

---

## Implementation

**Assistant:**

First, I examined the existing codebase to understand what needed to be simplified:

**Files found:**
- `main.rb` - Entry point with tool initialization
- `agent.rb` - Complex agent with LLM integration and tool execution
- `tool.rb`, `mock_llm.rb`, `calculator_tool.rb`, `search_tool.rb` - Supporting files

**Reasoning:** The current system was too complex with tool execution, LLM mocking, and conversation history. The goal was to create just three simple steps: listen for input, show thinking, and echo back the message.

### Simplified Agent Implementation

Created a minimal `agent.rb`:

```ruby
# Simplified agent demonstrating the listen-think-do loop
class Agent
  def run
    puts "Agent started. Type 'exit' to quit.\n\n"

    loop do
      # 1. LISTEN - Get user input
      print "user > "
      user_input = gets.chomp
      break if user_input.downcase == 'exit'

      # 2. THINK - Show thinking process
      puts "\n... thinking ...\n"

      # 3. DO - Echo back the message
      puts "agent > #{user_input}\n\n"
    end

    puts "\nAgent stopped."
  end
end
```

### Updated Main Entry Point

Simplified `main.rb` to remove all tool dependencies:

```ruby
#!/usr/bin/env ruby

# Main entry point for the basic agent system

require_relative 'agent'

puts "="*50
puts "Basic Agentic System (Pure Ruby)"
puts "="*50
puts "\nThis demonstrates the listen-think-do loop:"
puts "  1. LISTEN - Get user input"
puts "  2. THINK - Process the input"
puts "  3. DO - Respond to the user"
puts "="*50
puts

# Create and run the agent
agent = Agent.new
agent.run
```

### Testing

Verified the implementation works correctly:

```bash
ruby main.rb <<< "Hello world
exit"
```

**Output:**
```
==================================================
Basic Agentic System (Pure Ruby)
==================================================

This demonstrates the listen-think-do loop:
  1. LISTEN - Get user input
  2. THINK - Process the input
  3. DO - Respond to the user
==================================================

Agent started. Type 'exit' to quit.

user >
... thinking ...
agent > Hello world

user >
Agent stopped.
```

---

## Summary

Successfully simplified the agentic system to its bare minimum:

1. **Removed complexity:** Eliminated tools, LLM integration, and conversation history
2. **Clean CLI UI:** Implemented `user >` and `agent >` prompts as requested
3. **Core loop:** Listen → Think → Do (echo)
4. **Zero dependencies:** Just pure Ruby with a simple loop

The agent now demonstrates the fundamental listen-think-do pattern without any additional complexity. The unused tool files remain in the directory but are no longer loaded or referenced.

**Files modified:**
- `/Users/davekinkead/Projects/basic-agent/agent.rb` - Simplified to basic echo loop
- `/Users/davekinkead/Projects/basic-agent/main.rb` - Removed tool initialization

**To run:**
```bash
ruby main.rb
```
