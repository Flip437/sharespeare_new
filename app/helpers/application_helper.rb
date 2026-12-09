module ApplicationHelper
  def nav_link(name = nil, path = nil, &block)
    path, name = name, capture(&block) if block
    active = current_page?(path.to_s.split("?").first)
    link_to name, path, class: "navbar-link", aria: { current: (active ? "page" : nil) }
  end

  STATUS_BADGES = {
    "available" => "badge-success",
    "lent" => "badge-warning",
    "available_soon" => "badge-info",
    "lost" => "badge-default",
    "pending" => "badge-warning",
    "accepted" => "badge-success",
    "declined" => "badge-danger",
    "cancelled" => "badge-default",
    "finished" => "badge-info"
  }.freeze

  def status_badge(record)
    tag.span record.class.human_attribute_name("status.#{record.status}"),
             class: "badge #{STATUS_BADGES[record.status]}"
  end

  # En-tête de page en dégradé, à la manière des « page-header » du Now UI Kit.
  def page_header(title, subtitle = nil, &block)
    content_for :header do
      tag.header class: "page-header" do
        tag.div class: "container mx-auto max-w-5xl px-5 pt-10 pb-20" do
          safe_join([
            tag.h1(title, class: "text-3xl sm:text-4xl"),
            (tag.p(subtitle, class: "mt-2 max-w-2xl text-white/85") if subtitle),
            (capture(&block) if block)
          ].compact)
        end
      end
    end
  end

  def field_classes = "form-control"
  def primary_button_classes = "btn btn-primary"
  def secondary_button_classes = "btn btn-neutral"
  def danger_button_classes = "btn btn-danger"
end
