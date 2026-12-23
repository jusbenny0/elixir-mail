run = fn label, disposition ->
  raw = "Subject: x\r\nContent-Type: application/pdf\r\nContent-Disposition: #{disposition}\r\n\r\nbody"
  out =
    try do
      m = Mail.Parsers.RFC2822.parse(raw)
      r = try do Mail.Renderers.RFC2822.render(m) rescue e -> e.__struct__ end
      {Mail.get_attachments(m), m.headers["content-disposition"], r}
    rescue e -> {:raised, e.__struct__} end
  IO.puts("DEMO #{label}: #{inspect(out)}")
end
run.("single", "attachment; filename*=UTF-8''%E2%82%AC%20rates.pdf")
run.("fallback-first", "attachment; filename=\"rates.pdf\"; filename*=UTF-8''%E2%82%AC%20rates.pdf")
run.("latin1-continued", "attachment; filename*0*=ISO-8859-1''%A3%20; filename*1*=rates.pdf")
run.("raw-8bit", "attachment; filename=\"a.pdf\"\r\nX-Raw: caf\xE9")
