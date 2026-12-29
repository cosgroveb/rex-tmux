-- Keep links between Markdown pages usable in both GitHub and the built site.
function Link(link)
    link.target = link.target:gsub("^([%w_-]+)%.md(#?.*)$", "%1.html%2")
    return link
end
