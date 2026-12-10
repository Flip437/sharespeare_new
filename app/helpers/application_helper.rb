module ApplicationHelper
  def nav_link(name = nil, path = nil, &block)
    path, name = name, capture(&block) if block
    active = current_page?(path.to_s.split("?").first)
    link_to name, path, class: "nav-link", aria: { current: (active ? "page" : nil) }
  end

  # Photo du lecteur, ou pastille ronde avec ses initiales.
  # variant : :thumb (petits formats) ou :large (page du lecteur).
  def avatar(user, size: "size-9 text-sm", variant: :thumb)
    if user.avatar.attached? && user.avatar.persisted?
      image_tag user.avatar.variant(variant), alt: "", class: "#{size} flex-none rounded-full bg-stone-200 object-cover"
    else
      tag.span user.initials, class: "grid #{size} flex-none place-items-center rounded-full bg-emerald-900 font-medium text-emerald-50",
                              aria: { hidden: true }
    end
  end

  # Couleur de la pastille devant chaque statut.
  STATUS_DOTS = {
    "available" => "bg-emerald-600",
    "lent" => "bg-stone-400",
    "available_soon" => "bg-amber-500",
    "lost" => "bg-red-400",
    "pending" => "bg-amber-500",
    "accepted" => "bg-emerald-600",
    "declined" => "bg-red-400",
    "cancelled" => "bg-stone-400",
    "finished" => "bg-sky-500"
  }.freeze

  def status_badge(record, colors: "bg-stone-100 text-stone-700")
    tag.span class: "inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-medium #{colors}" do
      safe_join([ tag.span(class: "size-1.5 rounded-full #{STATUS_DOTS[record.status]}", aria: { hidden: true }),
                  record.class.human_attribute_name("status.#{record.status}") ])
    end
  end

  # Titre de page : un surtitre facultatif, un grand titre à empattements, un sous-titre.
  def page_header(title, subtitle = nil, eyebrow: nil, &block)
    content_for :header do
      tag.header class: "mx-auto w-full max-w-6xl px-6 pt-12 pb-10" do
        safe_join([
          (tag.p(eyebrow, class: "mb-3 text-sm font-medium tracking-widest text-emerald-800 uppercase") if eyebrow),
          tag.h1(title, class: "text-4xl leading-tight sm:text-5xl"),
          (tag.p(subtitle, class: "mt-3 max-w-2xl text-stone-600") if subtitle),
          (capture(&block) if block)
        ].compact)
      end
    end
  end

  # Barre qui montre le temps écoulé d'un emprunt en cours.
  # tone: :light sur fond clair, :dark sur fond vert foncé.
  def borrow_progress(borrow, tone: :light)
    percent = (borrow.elapsed_ratio * 100).round
    bar = borrow.overdue? ? "bg-red-500" : (tone == :dark ? "bg-amber-300" : "bg-emerald-700")
    track = tone == :dark ? "bg-white/10" : "bg-stone-200"
    label = tone == :dark ? "text-emerald-200/70" : (borrow.overdue? ? "text-red-700" : "text-stone-500")

    tag.div class: "flex items-center gap-3" do
      safe_join([
        tag.div(class: "h-1.5 flex-1 overflow-hidden rounded-full #{track}", role: "progressbar",
                aria: { valuenow: percent, valuemin: 0, valuemax: 100, label: t("borrows.progress.label") }) do
          tag.div(class: "h-full rounded-full #{bar}", style: "width: #{percent}%")
        end,
        tag.span(borrow_countdown(borrow), class: "text-xs font-medium whitespace-nowrap tabular-nums #{label}")
      ])
    end
  end

  def borrow_countdown(borrow)
    days = borrow.days_left
    if days.negative? then t("borrows.progress.overdue", count: -days)
    elsif days.zero? then t("borrows.progress.today")
    else t("borrows.progress.days_left", count: days)
    end
  end
end
