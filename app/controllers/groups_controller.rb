# frozen_string_literal: true

class GroupsController < ApplicationController
  def index
    render(Views::Groups::Index.new(groups: users_groups))
  end

  def show
    group = find_group
    unread = StoryRepository.unread_for(current_user)
    stories = StoryRepository.in_group(unread, group.id)
    stories = authorization.scope(stories)
    render(Views::Groups::Show.new(group:, stories:))
  end

  def create
    authorization.skip
    name = params[:group_name].to_s

    if GroupRepository.create(current_user, name)
      flash[:success] = t(".success")
    else
      flash[:error] = name_error(name)
    end
    redirect_to("/groups")
  end

  def update
    name = params[:group_name].to_s

    if GroupRepository.rename(find_group, name)
      flash[:success] = t(".success")
    else
      flash[:error] = name_error(name)
    end
    redirect_to("/groups")
  end

  def destroy
    GroupRepository.delete(find_group)

    flash[:success] = t(".success")
    redirect_to("/groups")
  end

  private

  def users_groups
    authorization.scope(GroupRepository.list)
  end

  # Another user's group isn't found.
  def find_group
    users_groups.find(params.expect(:id))
  end

  def name_error(name)
    name.blank? ? t("groups.errors.blank") : t("groups.errors.taken")
  end
end
