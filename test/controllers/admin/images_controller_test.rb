require "test_helper"
require "minitest/mock"

class Admin::ImagesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @auth = { "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials("admin", ENV.fetch("ADMIN_PASSWORD", "admin")) }
    @file = fixture_file_upload("drawing.jpg", "image/jpeg")
  end

  test "image list has a copy button next to each image name" do
    image = PoseImage.first
    get admin_images_path, headers: @auth
    assert_response :success
    assert_select "button[aria-label='Copy image name'][onclick*=?]", image.filename
  end

  test "upload form offers the license choice" do
    get new_admin_image_path, headers: @auth
    assert_response :success
    assert_match "CC BY 3.0", response.body
    assert_match "Artist link", response.body
  end

  test "CC0 upload stores the photo with no credit" do
    R2Uploader.stub(:upload, nil) do
      post admin_images_path, headers: @auth,
           params: { image_files: [ @file ], pose_image: { theme: "figures", tags: "gesture", license: "cc0" } }
    end

    image = PoseImage.find_by!(path: "poses/figures/drawing.jpg")
    assert_equal "cc0", image.license
    assert_nil image.author_name
  end

  test "CC BY 3.0 upload stores the artist credit" do
    R2Uploader.stub(:upload, nil) do
      post admin_images_path, headers: @auth,
           params: { image_files: [ @file ], pose_image: { theme: "figures", license: "cc_by_3",
                                                         author_name: "Jane Doe", author_url: "https://janedoe.com" } }
    end

    image = PoseImage.find_by!(path: "poses/figures/drawing.jpg")
    assert_equal [ "cc_by_3", "Jane Doe", "https://janedoe.com" ], [ image.license, image.author_name, image.author_url ]
  end

  test "CC BY 3.0 upload with the credit printed on the photo needs no artist" do
    R2Uploader.stub(:upload, nil) do
      post admin_images_path, headers: @auth,
           params: { image_files: [ @file ], pose_image: { theme: "figures", license: "cc_by_3", credit_on_photo: "1", author_name: "", author_url: "" } }
    end

    image = PoseImage.find_by!(path: "poses/figures/drawing.jpg")
    assert image.cc_by?
    assert image.credit_on_photo?
    refute image.requires_credit?
  end

  test "CC BY 3.0 upload without an artist uploads nothing" do
    uploads = 0
    R2Uploader.stub(:upload, ->(*, **) { uploads += 1 }) do
      assert_no_difference -> { PoseImage.count } do
        post admin_images_path, headers: @auth,
             params: { image_files: [ @file ], pose_image: { theme: "figures", license: "cc_by_3", author_name: "", author_url: "" } }
      end
    end

    assert_response :unprocessable_entity
    assert_equal 0, uploads
    assert_match "Nothing uploaded", response.body
  end

  test "editing a photo can switch it to CC BY 3.0 with a credit" do
    image = PoseImage.create!(theme: "figures", path: "poses/figures/existing.jpg")

    patch admin_image_path(image), headers: @auth,
          params: { pose_image: { theme: "figures", tags: "", license: "cc_by_3", author_name: "Jane Doe", author_url: "https://janedoe.com" } }

    assert_redirected_to admin_images_path(theme: "figures")
    assert_equal "Jane Doe", image.reload.author_name
  end

  test "library shows the CC BY credit label" do
    PoseImage.create!(theme: "figures", path: "poses/figures/by.jpg", license: "cc_by_3",
                      author_name: "Jane Doe", author_url: "https://janedoe.com")
    PoseImage.create!(theme: "figures", path: "poses/figures/printed.jpg", license: "cc_by_3", credit_on_photo: true)
    get admin_images_path, headers: @auth
    assert_match "CC BY · Jane Doe", response.body
    assert_match "CC BY · credit on photo", response.body
  end
end
