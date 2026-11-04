class PoseImage < ApplicationRecord
  THEMES = %w[figures faces hands_feet animals basic_shapes].freeze
  TAGS_BY_THEME = {
    "figures"      => %w[gesture figure],
    "faces"        => %w[portrait caricature],
    "hands_feet"   => %w[hand foot],
    "animals"      => %w[dog cat horse bird wildlife],
    "basic_shapes" => %w[sphere cube cylinder cone]
  }.freeze

  # Kept out of daily challenges and practice while we wait for a license reply from
  # Reference.Pictures (Oct 2026). They stay in the backstage library; empty this list to restore them.
  # Compared ignoring case, hyphens and underscores (files are named "Reference-Pictures_...").
  HIDDEN_FILENAME_PREFIXES = %w[Reference-Pictures].freeze

  # CC BY 3.0 photos must credit the artist: either printed on the photo itself (credit_on_photo),
  # or on screen as "Photo by <author_name>" linking to author_url
  LICENSES = { "cc0" => "CC0", "cc_by_3" => "CC BY 3.0" }.freeze

  validates :theme, presence: true, inclusion: { in: THEMES }
  validates :path,  presence: true, uniqueness: true
  validates :license, inclusion: { in: LICENSES.keys }
  with_options if: :requires_credit? do
    validates :author_name, presence: true
    validates :author_url, presence: true, format: { with: %r{\Ahttps?://\S+\z}, message: "must start with http:// or https://" }
  end

  normalizes :author_name, :author_url, with: ->(value) { value.strip.presence }
  before_validation :clear_credit_unless_required

  def cc_by?
    license == "cc_by_3"
  end

  # True when we must show the on-screen "Photo by" credit ourselves
  def requires_credit?
    cc_by? && !credit_on_photo?
  end

  def license_label
    LICENSES[license]
  end

  # The photo behind a pose URL, when it needs a "Photo by" credit (CC BY); nil otherwise
  def self.needing_credit_for(url)
    return if url.blank?
    image = find_by(path: url.delete_prefix("#{DailyPicker::R2_BASE_URL}/"))
    image if image&.requires_credit?
  end

  def tags_array
    tags.to_s.split(",").map(&:strip).reject(&:empty?)
  end

  def tags_array=(arr)
    self.tags = Array(arr).reject(&:empty?).join(",")
  end

  def filename
    File.basename(path)
  end

  # True when the file name, or any folder in its path, starts with a hidden prefix
  def hidden?
    normalize = ->(s) { s.downcase.delete("-_") }
    path.split("/").any? do |part|
      HIDDEN_FILENAME_PREFIXES.any? { |prefix| normalize.(part).start_with?(normalize.(prefix)) }
    end
  end

  def url
    "#{DailyPicker::R2_BASE_URL}/#{path}"
  end

  private

  # Only an on-screen credit needs artist details; "printed on photo" only means something for CC BY
  def clear_credit_unless_required
    self.credit_on_photo = false unless cc_by?
    return if requires_credit?
    self.author_name = nil
    self.author_url = nil
  end
end
