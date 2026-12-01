# Texto que llega todo en mayúsculas desde BICYT o Crossref ("JOURNAL OF
# ARACHNOLOGY", "POMPOZZI") pasado a tipo título. Lo que ya viene mezclado no
# se toca. No sirve para títulos de artículos: rompería los nombres
# científicos ("Grammostola schulzei" quedaría "Grammostola Schulzei").
module Titlecase
  SMALL_WORDS = %w[of and the in on for de del la las los el y e en da do dos das et du des].to_set.freeze

  def self.from_caps(text)
    return text if text.blank? || text != text.upcase

    text.downcase.split(/(\s+|-)/).each_with_index.map do |word, index|
      index.positive? && SMALL_WORDS.include?(word) ? word : word.capitalize
    end.join
  end
end
