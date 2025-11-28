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
