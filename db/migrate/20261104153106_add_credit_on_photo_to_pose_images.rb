class AddCreditOnPhotoToPoseImages < ActiveRecord::Migration[8.1]
  def change
    # CC BY photos whose credit is already printed on the image need no on-screen credit
    add_column :pose_images, :credit_on_photo, :boolean, null: false, default: false
  end
end
