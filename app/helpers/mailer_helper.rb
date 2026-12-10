# Les clients mail ignorent les feuilles de style : tout est en style inline.
module MailerHelper
  BRAND = "#064e3b".freeze # emerald-900
  ACCENT = "#fcd34d".freeze # amber-300

  def mail_button(label, url)
    link_to label, url, style: "display:inline-block;background:#{BRAND};color:#ffffff;text-decoration:none;" \
                               "font-weight:600;padding:12px 28px;border-radius:999px;"
  end

  def mail_quote(text)
    tag.blockquote simple_format(text, {}, wrapper_tag: "span"),
                   style: "margin:16px 0;padding:4px 16px;border-left:2px solid #{ACCENT};" \
                          "font-family:Georgia,serif;font-style:italic;color:#44403c;"
  end

  def mail_date(date) = l(date, format: :long)
end
