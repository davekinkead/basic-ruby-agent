# Base class for all tools
class Tool
  attr_reader :name

  def definition
    raise NotImplementedError, "Subclasses must implement #definition"
  end

  def execute(arguments)
    raise NotImplementedError, "Subclasses must implement #execute"
  end
end
