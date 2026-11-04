require "test_helper"

class PoseImageTest < ActiveSupport::TestCase
  test "new photos default to CC0 with no credit" do
    image = PoseImage.create!(theme: "figures", path: "poses/figures/new.jpg")
    assert_equal "cc0", image.license
    refute image.requires_credit?
  end

  test "CC BY 3.0 needs an artist name and an http(s) link" do
    image = PoseImage.new(theme: "figures", path: "poses/figures/by.jpg", license: "cc_by_3")
    refute image.valid?
    assert_includes image.errors[:author_name], "can't be blank"
    assert_includes image.errors[:author_url], "can't be blank"

    image.author_name = " Jane Doe "
    image.author_url = "janedoe.com"
    refute image.valid?
    assert_includes image.errors[:author_url], "must start with http:// or https://"

    image.author_url = "https://janedoe.com"
    assert image.valid?
    assert_equal "Jane Doe", image.author_name
  end

  test "switching back to CC0 drops the credit" do
    image = PoseImage.create!(theme: "figures", path: "poses/figures/by.jpg", license: "cc_by_3",
                              author_name: "Jane Doe", author_url: "https://janedoe.com")
    image.update!(license: "cc0")
    assert_nil image.author_name
    assert_nil image.author_url
  end

  test "CC BY with the credit printed on the photo needs no artist details and no on-screen credit" do
    image = PoseImage.create!(theme: "figures", path: "poses/figures/DSC_0305.jpg", license: "cc_by_3", credit_on_photo: true,
                              author_name: "Ignored", author_url: "https://ignored.example")
    refute image.requires_credit?
    assert_nil image.author_name
    assert_nil PoseImage.needing_credit_for("#{DailyPicker::R2_BASE_URL}/#{image.path}")
  end

  test "'printed on photo' only applies to CC BY" do
    image = PoseImage.create!(theme: "figures", path: "poses/figures/x.jpg", license: "cc0", credit_on_photo: true)
    refute image.credit_on_photo?
  end

  test "rejects unknown licenses" do
    refute PoseImage.new(theme: "figures", path: "poses/figures/x.jpg", license: "cc_by_nc").valid?
  end
end
