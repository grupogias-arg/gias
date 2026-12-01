class CampaignsController < ApplicationController
  def index
    @campaigns = Campaign.recent.with_attached_photos.includes(:locations)
    @mapped_campaigns = @campaigns.select { |campaign| campaign.map_points.any? }
  end
end
