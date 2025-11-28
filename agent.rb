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
      puts "\n... thinking ...\n\n"

      # 3. DO - Echo back the message
      puts "agent > #{user_input}\n\n"
    end

    puts "\nAgent stopped."
  end
end
