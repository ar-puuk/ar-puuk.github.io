-- Banner pieces for a research page (see assets/html/research-page/title-block.html), built from
-- the front matter each page already has, so nothing is written twice:
--
--   research-eyebrow   "Journal Article · Transportation Research Record · 2023"
--                      type:  pub-info.type, else from citation.type
--                      venue: pub-info.venue, else citation.container-title
--                      year:  citation.issued, else the year of `date`
--   research-links     link buttons from pub-info.links, the same list the Research listing
--                      uses; a link marked `listing-only: true` is left off the page. Local
--                      files (`local: true`) are relative to the page folder, which is also
--                      where the rendered page lives, so their url works as written.

local function str(v) return v and pandoc.utils.stringify(v) or "" end

local function esc(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

-- CSL types used on this site, and how the banner names them
local TYPE_LABELS = {
  ["article-journal"]  = "Journal Article",
  ["paper-conference"] = "Conference Paper",
  ["manuscript"]       = "Working Paper",
  ["report"]           = "Report",
  ["speech"]           = "Presentation",
  ["thesis"]           = "Thesis",
  ["chapter"]          = "Book Chapter",
}

local function raw(html)
  return pandoc.MetaInlines({ pandoc.RawInline("html", html) })
end

function Meta(meta)
  if not FORMAT:match("html") then return nil end
  local info = meta["pub-info"] or {}
  local cite = meta["citation"]
  if type(cite) ~= "table" then cite = {} end

  -- eyebrow line
  local kind = str(info.type)
  if kind == "" then kind = TYPE_LABELS[str(cite.type)] or "" end
  local venue = str(info.venue)
  if venue == "" then venue = str(cite["container-title"]) end
  local year = str(cite.issued):match("%d%d%d%d") or str(meta.date):match("%d%d%d%d") or ""

  local parts = {}
  if kind ~= "" then table.insert(parts, '<span class="research-type">' .. esc(kind) .. '</span>') end
  if venue ~= "" then table.insert(parts, '<span class="research-venue">' .. esc(venue) .. '</span>') end
  if year ~= "" then table.insert(parts, '<span class="research-year">' .. esc(year) .. '</span>') end
  if #parts > 0 then
    meta["research-eyebrow"] = raw(table.concat(parts, '<span class="research-sep" aria-hidden="true">&#183;</span>'))
  end

  -- link buttons
  local items = {}
  for _, link in ipairs(info.links or {}) do
    if str(link["listing-only"]) ~= "true" then
      table.insert(items, string.format(
        '<li><a class="research-link" href="%s"><i class="%s" aria-hidden="true"></i> %s</a></li>',
        esc(str(link.url)), esc(str(link.icon)), esc(str(link.name))))
    end
  end
  if #items > 0 then
    meta["research-links"] = raw('<ul class="research-links">' .. table.concat(items) .. '</ul>')
  end

  return meta
end
