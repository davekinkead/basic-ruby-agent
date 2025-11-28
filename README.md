# Basic Agentic System (Pure Ruby)

A minimal implementation of an agentic assistant demonstrating the listen-think-do loop pattern.

## Architecture

```
┌─────────────────────────────────────────┐
│           Agent (Orchestrator)          │
│                                         │
│  1. LISTEN - Get user input            │
│  2. THINK - Send to LLM + tools        │
│  3. Tool call? → DO - Execute tools    │
│  4. THINK AGAIN - Send results to LLM  │
│  5. Return final response               │
└─────────────────────────────────────────┘
         │                    │
         ↓                    ↓
   ┌──────────┐         ┌─────────┐
   │ Mock LLM │         │  Tools  │
   └──────────┘         └─────────┘
                             │
                    ┌────────┴────────┐
                    ↓                 ↓
              Calculator          Search
```

## Components

- **Agent** (`agent.rb`): Main orchestrator with the listen-think-do loop
- **MockLLM** (`mock_llm.rb`): Simulated LLM with basic intent detection and tool calling
- **Tool** (`tool.rb`): Base class for all tools
- **Tools**:
  - `CalculatorTool`: Basic arithmetic operations
  - `SearchTool`: Mock web search

## Running

```bash
ruby main.rb
```

Or:

```bash
./main.rb
```

## Example Usage

```
You: calculate 15 + 25

[Agent is thinking...]
[Agent wants to use tools: calculator]
  → Executing calculator with {"operation"=>"add", "a"=>15, "b"=>25}
  → Result: 40.0
[Agent processing tool results...]

Agent: Based on the results: 40.0
```

## How It Works

1. User provides input
2. Mock LLM analyzes input and decides:
   - Return text response directly, OR
   - Call one or more tools
3. If tools are called:
   - Agent executes each tool
   - Results are sent back to the LLM
   - LLM formulates final response
4. Response is shown to user
5. Loop continues

## Next Steps

- Replace `MockLLM` with real LLM API (Anthropic Claude, OpenAI, etc.)
- Add more sophisticated tools
- Add conversation memory/context
- Handle multi-turn tool calling
- Add error handling and validation
