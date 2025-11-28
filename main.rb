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
