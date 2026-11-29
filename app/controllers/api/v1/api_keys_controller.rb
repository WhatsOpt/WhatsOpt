# frozen_string_literal: true

class Api::V1::ApiKeysController < Api::ApiController
  # PUT/PATCH /api/v1/users/1/api_key
  # Return the new key: only its digest is stored, it cannot be displayed again
  def update
    @user = User.find(params[:user_id])
    authorize @user
    key = @user.reset_api_key!
    if key
      json_response({ api_key: key })
    else
      json_response({ message: @user.errors.full_messages.join(", ") }, :unprocessable_content)
    end
  end
end
