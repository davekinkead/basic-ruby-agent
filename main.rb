#!/usr/bin/env ruby

# Main entry point for the basic agent system

require_relative 'agent'
require_relative 'tool'
require_relative 'mock_llm'
require_relative 'tools/calculator_tool'
require_relative 'tools/search_tool'

puts "="*50
puts "Basic Agentic System (Pure Ruby)"
puts "="*50
puts "\nThis demonstrates the listen-think-do loop:"
puts "  1. LISTEN - Get user input"
puts "  2. THINK - LLM decides to respond or use tools"
puts "  3. DO - Execute tools if needed"
puts "  4. THINK AGAIN - LLM formulates response"
puts "\nAvailable tools:"
puts "  - calculator: Basic arithmetic"
puts "  - search: Mock web search"
puts "\nTry:"
puts "  - 'calculate 15 + 25'"
puts "  - 'search for Ruby programming'"
puts "  - 'what's the weather?'"
puts "="*50
puts

# Initialize the LLM client (mocked)
llm = MockLLM.new

# Initialize tools
tools = [
  CalculatorTool.new,
  SearchTool.new
]

# Create and run the agent
agent = Agent.new(llm, tools)
agent.run
