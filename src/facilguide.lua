--- facilguide - Lua internationalization utilities for multi-language websites.
-- Provides locale detection from URL paths, localized path generation,
-- hreflang tag output for SEO, and supported locale validation.
--
-- @module facilguide
-- @author Arnaud Leroy
-- @license MIT
-- @see https://facil.guide

local facilguide = {}

facilguide._VERSION = "0.1.0"

--- Supported locales with their metadata.
-- Each locale has a language name, native name, and BCP 47 tag.
facilguide.LOCALES = {
  en = { language = "English",    native = "English",    tag = "en" },
  es = { language = "Spanish",    native = "Espanol",    tag = "es" },
  fr = { language = "French",     native = "Francais",   tag = "fr" },
  pt = { language = "Portuguese", native = "Portugues",  tag = "pt" },
  it = { language = "Italian",    native = "Italiano",   tag = "it" },
}

--- The default locale when none is detected.
facilguide.DEFAULT_LOCALE = "en"

--- The base URL used for generating hreflang tags.
facilguide.BASE_URL = "https://facil.guide"

--- Detect the locale from a URL path.
-- Looks for a two-letter locale prefix at the start of the path
-- (e.g. "/es/guia/..." returns "es"). If no recognized prefix is found,
-- returns the default locale ("en").
-- @tparam string path The URL path (e.g. "/fr/article/setup").
-- @treturn string The detected locale code.
-- @treturn string The remaining path after removing the locale prefix.
function facilguide.detect_locale(path)
  if type(path) ~= "string" or path == "" then
    return facilguide.DEFAULT_LOCALE, "/"
  end
  -- Normalize: ensure leading slash
  if path:sub(1, 1) ~= "/" then
    path = "/" .. path
  end
  -- Match /xx/ or /xx at start
  local locale, rest = path:match("^/(%l%l)(/.*)$")
  if not locale then
    locale, rest = path:match("^/(%l%l)$")
    if locale then
      rest = "/"
    end
  end
  if locale and facilguide.LOCALES[locale] and locale ~= "en" then
    return locale, rest
  end
  return facilguide.DEFAULT_LOCALE, path
end

--- Build a localized path from a locale code and a base path.
-- English paths have no prefix. Other locales get a prefix like "/es/path".
-- @tparam string locale The locale code (e.g. "fr").
-- @tparam string path The base path (e.g. "/guide/wifi").
-- @treturn string The localized path.
function facilguide.localized_path(locale, path)
  if type(path) ~= "string" or path == "" then
    path = "/"
  end
  if path:sub(1, 1) ~= "/" then
    path = "/" .. path
  end
  if type(locale) ~= "string" or locale == "" or locale == "en" then
    return path
  end
  if not facilguide.LOCALES[locale] then
    return path
  end
  -- Avoid double slash
  if path == "/" then
    return "/" .. locale .. "/"
  end
  return "/" .. locale .. path
end

--- Generate hreflang link tags for a given base path.
-- Produces one tag per supported locale plus an x-default entry pointing
-- to the English version. Output is ready to insert into an HTML head.
-- @tparam string path The canonical path without locale prefix (e.g. "/guide/wifi").
-- @tparam[opt] string base_url Override the base URL (defaults to facilguide.BASE_URL).
-- @treturn string A newline-separated string of link elements.
function facilguide.hreflang_tags(path, base_url)
  base_url = base_url or facilguide.BASE_URL
  if type(path) ~= "string" or path == "" then
    path = "/"
  end
  if path:sub(1, 1) ~= "/" then
    path = "/" .. path
  end
  -- Remove trailing slash for consistency, except root
  if #path > 1 and path:sub(-1) == "/" then
    path = path:sub(1, -2)
  end

  local tags = {}
  -- Sort locales for deterministic output
  local sorted = {}
  for code in pairs(facilguide.LOCALES) do
    sorted[#sorted + 1] = code
  end
  table.sort(sorted)

  for _, code in ipairs(sorted) do
    local loc_path = facilguide.localized_path(code, path)
    local href = base_url .. loc_path
    tags[#tags + 1] = string.format(
      '<link rel="alternate" hreflang="%s" href="%s" />',
      facilguide.LOCALES[code].tag, href
    )
  end
  -- x-default points to English
  tags[#tags + 1] = string.format(
    '<link rel="alternate" hreflang="x-default" href="%s%s" />',
    base_url, path
  )
  return table.concat(tags, "\n")
end

--- Return a sorted list of all supported locale codes.
-- @treturn table A list of locale code strings (e.g. {"en", "es", "fr", ...}).
function facilguide.locales()
  local codes = {}
  for code in pairs(facilguide.LOCALES) do
    codes[#codes + 1] = code
  end
  table.sort(codes)
  return codes
end

--- Check whether a locale code is supported.
-- @tparam string code The locale code to check.
-- @treturn boolean True if the locale is supported.
function facilguide.is_supported(code)
  if type(code) ~= "string" then
    return false
  end
  return facilguide.LOCALES[code] ~= nil
end

return facilguide
