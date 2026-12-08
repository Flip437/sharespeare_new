module ApplicationHelper
  def nav_link(name = nil, path = nil, &block)
    path, name = name, capture(&block) if block
    active = current_page?(path.to_s.split("?").first)
    classes = active ? "font-semibold text-blue-700" : "text-gray-700 hover:text-blue-700"
    link_to name, path, class: "inline-flex items-center #{classes}", aria: { current: (active ? "page" : nil) }
  end

  STATUS_COLORS = {
    "available" => "bg-green-100 text-green-800",
    "lent" => "bg-amber-100 text-amber-800",
    "available_soon" => "bg-blue-100 text-blue-800",
    "lost" => "bg-gray-200 text-gray-700",
    "pending" => "bg-amber-100 text-amber-800",
    "accepted" => "bg-green-100 text-green-800",
    "declined" => "bg-red-100 text-red-800",
    "cancelled" => "bg-gray-200 text-gray-700",
    "finished" => "bg-blue-100 text-blue-800"
  }.freeze

  def status_badge(record)
    tag.span record.class.human_attribute_name("status.#{record.status}"),
             class: "inline-block rounded-full px-2.5 py-0.5 text-xs font-medium #{STATUS_COLORS[record.status]}"
  end

  def field_classes
    "block w-full rounded-md border border-gray-300 bg-white px-3 py-2 shadow-sm focus:outline-blue-600"
  end

  def primary_button_classes
    "inline-block cursor-pointer rounded-md bg-blue-600 px-3.5 py-2 font-medium text-white hover:bg-blue-500"
  end

  def secondary_button_classes
    "inline-block cursor-pointer rounded-md border border-gray-300 bg-white px-3.5 py-2 font-medium text-gray-700 hover:bg-gray-100"
  end

  def danger_button_classes
    "inline-block cursor-pointer rounded-md border border-red-300 bg-white px-3.5 py-2 font-medium text-red-700 hover:bg-red-50"
  end
end
