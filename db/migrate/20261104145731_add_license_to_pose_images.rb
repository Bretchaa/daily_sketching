class AddLicenseToPoseImages < ActiveRecord::Migration[8.1]
  def change
    # Every photo uploaded before this counts as CC0
    add_column :pose_images, :license, :string, null: false, default: "cc0"
    add_column :pose_images, :author_name, :string
    add_column :pose_images, :author_url, :string
  end
end
