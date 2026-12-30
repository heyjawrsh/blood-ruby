# Methods the class gate does not ask for, each with its reason. Every run prints the ones that apply.
module Exclusions
  LAZY = 'private alias that CRuby keeps for its own C code'
  STATE = 'private view of the generator state in C, used by its own Marshal hooks'
  CRYPT = "deprecated in Ruby 4.1, and the result comes from the platform's crypt(3): it comes later, through the C library service"

  TABLE = {
    'Random#left' => STATE, 'Random#state' => STATE, 'Random#marshal_dump' => STATE, 'Random#marshal_load' => STATE,
    'String#crypt' => CRYPT
  }.freeze

  PATTERNS = {
    /\AEnumerator::Lazy#_enumerable_/ => LAZY
  }.freeze

  def self.reason(id) = TABLE[id] || PATTERNS.find { |re, _| re.match?(id) }&.last
end
