h = fn cs, s ->
  if String.upcase(cs) == "ISO-8859-1", do: :unicode.characters_to_binary(s, :latin1, :utf8), else: s
end
run = fn f ->
  try do f.() rescue e -> "RAISE " <> inspect(e.__struct__) <> " " <> String.slice(inspect(Exception.message(e)), 0, 70) end
end
long = String.duplicate("a%20", 100_000)
cd = [
  utf8: "filename*=UTF-8''%E2%82%AC%20r.pdf",
  utf8_lowerhex: "filename*=utf-8''%e2%82%ac%20r.pdf",
  key_upper: "FILENAME*=UTF-8''%E2%82%AC.pdf",
  latin1: "filename*=ISO-8859-1''%A3.pdf",
  latin1_lang: "filename*=ISO-8859-1'en'%A3.pdf",
  unknown_cs: "filename*=X-FOO''a%20b.pdf",
  empty_cs: "filename*=''a%20b.pdf",
  empty_cs_lang: "filename*='en'a%20b.pdf",
  bad_zz: "filename*=UTF-8''a%zz.pdf",
  bad_tail: "filename*=UTF-8''a%2",
  quoted: "filename*=\"UTF-8''%E2%82%AC.pdf\"",
  quoted_semicolon: "filename*=\"UTF-8''a;b.pdf\"; size=1",
  enc_semicolon: "filename*=UTF-8''a%3Bb.pdf",
  apostrophe: "filename*=UTF-8''it's.pdf",
  apostrophe_enc: "filename*=UTF-8''it%27s.pdf",
  no_quotes: "filename*=r.pdf",
  one_quote: "filename*=UTF-8'r.pdf",
  empty: "filename*=",
  empty_ext: "filename*=UTF-8''",
  bad_utf8: "filename*=UTF-8''%FF%FE.pdf",
  raw8: "filename*=UTF-8''\xE9.pdf",
  raw_utf8: "filename*=UTF-8''é.pdf",
  plain_raw8: "filename=\xE9.pdf",
  plain_raw8_q: "filename=\"\xE9.pdf\"",
  plus: "filename*=UTF-8''a+b.pdf",
  space_before_star: "filename *=UTF-8''a%20b.pdf",
  space_after_eq: "filename*= UTF-8''a%20b.pdf",
  folded: "\r\n filename*=UTF-8''a%20b.pdf",
  trailing_semi: "filename*=UTF-8''a%20b.pdf;",
  crlf: "filename*=UTF-8''a%0D%0AX: y.pdf",
  nul: "filename*=UTF-8''a%00.pdf",
  slash: "filename*=UTF-8''..%2F..%2Fx",
  encword_inside: "filename*=UTF-8''%3D%3FUTF-8%3FQ%3Fa%3F%3D",
  encword_badenc: "filename*=UTF-8''%3D%3Fa%3Fz%3Fb%3F%3D",
  encword_badb64: "filename*=UTF-8''%3D%3Fa%3FB%3F!!!%3F%3D",
  plain_encword_badenc: "filename=\"=?a?z?b?=\"",
  plain_encword: "filename=\"=?ISO-8859-1?Q?=A3.pdf?=\"",
  c0ext: "filename*0*=UTF-8''a%20; filename*1*=b%20c; filename*2=d.pdf",
  c0ext_latin1: "filename*0*=ISO-8859-1''%A3; filename*1=d.pdf",
  c0ext_only: "filename*0*=UTF-8''a%20b",
  c0ext_noquote: "filename*0*=abc",
  c0plain: "filename*0=\"a\"; filename*1=\"b.pdf\"",
  c0plain_then_star: "filename*0=\"a\"; filename*=UTF-8''b%20c",
  star_then_1: "filename*=UTF-8''a%20b; filename*1=c",
  star_then_1ext: "filename*=UTF-8''a%20b; filename*1*=%20c",
  star_twice: "filename*=UTF-8''a%20; filename*=UTF-8''b%20",
  both_plain_first: "filename=\"EUR.pdf\"; filename*=UTF-8''%E2%82%AC.pdf",
  both_ext_first: "filename*=UTF-8''%E2%82%AC.pdf; filename=\"EUR.pdf\"",
  both_plain_bad_ext: "filename=\"EUR.pdf\"; filename*=bad",
  both_bad_ext_first: "filename*=bad; filename=\"EUR.pdf\"",
  double_star: "filename**=UTF-8''a%20b",
  long: "filename*=UTF-8''" <> long
]
show = fn t ->
  s = inspect(t, limit: :infinity, printable_limit: :infinity)
  if byte_size(s) > 400, do: String.slice(s, 0, 60) <> "...#{byte_size(s)}", else: s
end
go = fn name, raw, opts ->
  r = run.(fn ->
    m = Mail.Parsers.RFC2822.parse(raw, opts)
    hd = {m.headers["content-disposition"], m.headers["content-type"], m.multipart}
    att = run.(fn -> Mail.get_attachments(m) end)
    rt = run.(fn ->
      m2 = m |> Mail.Renderers.RFC2822.render() |> Mail.Parsers.RFC2822.parse(opts)
      h2 = {m2.headers["content-disposition"], m2.headers["content-type"], m2.multipart}
      if h2 == hd, do: :same, else: h2
    end)
    {hd, att, rt}
  end)
  case r do
    {a, b, c} -> IO.puts("#{name} | hdr #{show.(a)} | att #{show.(b)} | rt #{show.(c)}")
    s -> IO.puts("#{name} | #{s}")
  end
end
for {n, p} <- cd do
  raw = "Subject: x\r\nContent-Type: application/pdf\r\nContent-Disposition: attachment; #{p}\r\n\r\nbody"
  go.(n, raw, [])
  if n in [:latin1, :latin1_lang, :c0ext_latin1, :unknown_cs, :empty_cs, :utf8], do: go.("#{n}+handler", raw, charset_handler: h)
end
go.("ct_name", "Content-Type: application/pdf; name*=UTF-8''%E2%82%AC.pdf\r\nContent-Disposition: attachment\r\n\r\nbody", [])
go.("ct_boundary", "Content-Type: multipart/mixed; boundary*=us-ascii''a%20b\r\n\r\n--a b\r\nContent-Type: text/plain\r\n\r\nhi\r\n--a b--", [])
go.("ct_charset", "Content-Type: text/plain; charset*=us-ascii''utf-8\r\n\r\nhi", charset_handler: h)
for {n, hdr} <- [subj_raw8: "Subject: caf\xE9 x", subj_utf8: "Subject: café", from_raw8: "From: \"caf\xE9\" <a@example.com>", subj_enc_latin1: "Subject: =?ISO-8859-1?Q?caf=E9?= x",
  dkim: "DKIM-Signature: v=1; a=rsa-sha256; d=example.com; b*=x; bh=abc=="] do
  IO.puts("#{n} | " <> show.(run.(fn -> Mail.Parsers.RFC2822.parse(hdr <> "\r\n\r\nb").headers end)))
end
{us, _} = :timer.tc(fn -> run.(fn -> Mail.Parsers.RFC2822.parse("Content-Disposition: attachment; filename*=UTF-8''#{long}%zz\r\n\r\nb") end) end)
IO.puts("cas dlouhe neplatne: #{div(us, 1000)} ms")
