# Les clients mail ignorent les feuilles de style : tout est en style inline.
module MailerHelper
  BRAND = "#f96332".freeze

  def mail_button(label, url)
    link_to label, url, style: "display:inline-block;background:#{BRAND};color:#ffffff;text-decoration:none;" \
                               "font-weight:600;padding:12px 28px;border-radius:999px;"
  end

  def mail_quote(text)
    tag.blockquote simple_format(text, {}, wrapper_tag: "span"),
                   style: "margin:16px 0;padding:12px 16px;background:#fff4ef;border-left:3px solid #{BRAND};" \
                          "border-radius:6px;color:#444;"
  end

  def mail_date(date) = l(date, format: :long)
end
