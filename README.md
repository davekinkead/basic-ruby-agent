# Basic Agentic System in Pure Ruby

A minimal implementation of an agentic assistant demonstrating the **listen-think-act loop** pattern. Built entirely with Claude using natural language prompts.

This repo shows you how to create an agentic system - no frameworks, just pure Ruby - in less than 100 lines of code.

## What is an Agentic System?

An agent is just an LLM that has access to tools. An agentic system is just the orchestration of of agents via simple loop that can:
1. **Listen** - Accept user input
2. **Think** - Process input with an LLM that can decide to use tools
3. **Act** - Execute tools and return results to the LLM

The key architectural insight is this ... the agentic system scaffolds the loop and provides tools whiel the LLM decides whether to respond directly or use tools. When it uses tools, results flow back to the LLM for further processing.

## Architecture

```
┌─────────────────────────────────────────┐
│           Agent (Orchestrator)          │
│                                         │
│  1. LISTEN - Get user input             │
│  2. THINK - Send to LLM + tools         │
│  3. Tool call? → ACT - Execute tools    │
│  4. THINK AGAIN - Send results to LLM   │
│  5. Return final response               │
└─────────────────────────────────────────┘
         │                    │
         ↓                    ↓
   ┌───────────┐         ┌─────────┐
   │ Claude AI │         │  Tools  │
   └───────────┘         └─────────┘
                              │
                    ┌─────────┴──────────┐
                    ↓                    ↓
               find_files            read_file
```

## Components

- **Agent** (`agent.rb`): Main orchestrator implementing the listen-think-act loop (~95 lines)
- **LLMClient** (`llm_client.rb`): HTTP client for Anthropic's Claude API (~45 lines)
- **BaseTool** (`tools/base_tool.rb`): DSL for declaratively defining tools (~55 lines)
- **Tools**:
  - `FindFilesTool`: Find files using glob patterns
  - `ReadFileTool`: Read file contents with optional pattern matching
- **Logger** (`logger.rb`): Simple console output formatting

Total core code: ~200 lines of Ruby.

## Setup

1. Install dependencies:
```bash
bundle install
```

2. Create a `.env` file with your Anthropic API key:
```bash
CLAUDE_API_KEY=your_api_key_here
```

3. Run the agent:
```bash
ruby main.rb
# or
./main.rb
```

## Example Usage

```
user > Find all Ruby files in this project

... thinking ...

... using tool: find_files {"pattern"=>"**/*.rb"} ...

... thinking ...

agent > I found 7 Ruby files in your project:
- agent.rb
- llm_client.rb
- logger.rb
- main.rb
- tools/base_tool.rb
- tools/find_files_tool.rb
- tools/read_file_tool.rb

user > Read the agent.rb file

... thinking ...

... using tool: read_file {"file_path"=>"agent.rb"} ...

... thinking ...

agent > The agent.rb file contains the main Agent class that orchestrates
the listen-think-act loop. Here's what it does... [explains code]
```

## How It Works

The core loop in `agent.rb:23-28` is remarkably simple:

```ruby
loop do
  result = act(think)
  break result if result.is_a?(String)
end
```

1. **LISTEN**: User provides input, added to conversation history
2. **THINK**: Send conversation + tool definitions to Claude API
3. **ACT**:
   - If Claude responds with text → return it (loop breaks)
   - If Claude requests tools → execute them, add results to history (loop continues)
4. **Repeat**: Loop back to THINK with updated history

LLMs are stateless. We provide context and persist state by giving the LLM the entire conversation history in each request. This has major implications for context management.

## Building Your Own Tools

Tools use a simple DSL. Here's the complete `FindFilesTool`:

```ruby
class FindFilesTool < BaseTool
  tool_name 'find_files'
  tool_description 'Find files matching a glob pattern'

  input_property :pattern,
    type: 'string',
    description: 'Glob pattern like "*.rb" or "**/*.json"',
    required: true

  def execute(input)
    files = Dir.glob(input['pattern'])
    "Found #{files.length} file(s):\n" + files.join("\n")
  end
end
```

That's it! The DSL automatically generates the JSON schema that Claude needs. And this is actually overkill. Claude since 3.7 is well versed in bash. We could simplify things even further by creating a single bash tool that claude could use to `glob`, `grep`, and even `rm -R` if we let it!

## Socratic Vibing

This entire codebase was created through conversation with Claude Code. Check `/history` to see the full development process - from initial concept to the final implementation.

Key moments:
- Started with a mock LLM to understand the pattern
- Refactored to use real Claude API
- Extracted tools with a DSL for cleaner definitions
- Simplified the core loop to its essence

Almost every line of code was written by Claude based on natural language instructions.

## Why This Matters

Most agent tutorials use heavy frameworks (LangChain, etc.) that hide the core concepts. This implementation shows you:

- The listen-think-act loop is just ~10 lines of code
- Tool calling is just JSON schemas + execution logic
- You don't need frameworks to build agentic systems
- The pattern is simple enough to understand completely
- Ruby is a great language for agentic use. Signal vs noise is probably much more important that type feedback.

## Next Steps

Want to extend this? Try:

- Add more tools (web search, file writing, shell commands)
- Implement conversation persistence (save to disk)
- Add streaming responses for longer outputs
- Build a web interface instead of CLI
- Add multi-agent collaboration

And yes, Claude did write most of this readme. My limited intervention outside of prompting was to remove comments and tidy up this document.
