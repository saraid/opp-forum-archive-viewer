# Materialization

The advantage of materialization is that everything is pre-rendered and immediately ready to go. The disadvantage is the sheer quantity of storage space needed.

- [x] Materialize every thread into an html file. (There are currently 53k.)
  - This turned out to need ~50 gigs for forums and threads.
  - That's way too much to be served by GitHub Pages, if I'm reading stuff correctly.
- [ ] Materialize every post into an html file. (There are currently 1m.)
- [ ] Materialize every forum such that you can search it.

# Database-ify

But how do you read from this database?

- [x] Push all the data into a SQLite database.
  - This took ~3h and ~2gb.
  - [ ] I think instead it might be better to partition the database by folder.
    - Then the WASM can be a new page per-folder, rather than loading everything at once.
    - I might try for doing two kinds of partition: partition by subforum when those subforums are big (like the stuff in White Wolf), and then partition by superforum when they're small (like Announcements), but that might be unnecessarily complex.
- [ ] Index by thread title.
- [ ] Index by user.
- [ ] Full text index?

## WASM-ify

I need to remember how to build WASM binaries again, but I think it should be
doable.  The WASM binary would pull the sqlite database (currently ~2 gig) 
from GitHub, and then materialize views at need. As a bonus, this means that
views are flexible, so pagination becomes permissible and more dynamic views
such as search results are viable.

You might also consider something like PGlite, a WASM binary for PostgreSQL,
but I haven't dug into how that works, so I'm not sure how I'd load data into
that. The benefit of SQLite is that the user should be able to download the
DB file and that gets you full access.

As a double bonus, this can be the basis for building a hosted webapp, too,
but I definitely don't want to pay for hosting anywhere.

- [ ] Materialize stuff from the database, instead of from the archive.
  - This is gonna need a hefty refactor.

# Fix Links

Only really relevant after a hosting solution has been decided, I guess.

- [ ] Links to other forum posts.
- [ ] Links to other forum threads.
- [ ] Links to forum users.

# Fix bugs

- [x] Unicode isn't getting encoded into HTML properly when looping through Ruby.
- [ ] Fix `h-hide-on-wide-column` or whatever not working; missing some kind of CSS.
- [ ] Fix not marking post-ids.
- [ ] Actually link the last post.

# Aesthetics

- [ ] Fix the breadcrumbs.
- [ ] Fix spacing between subforums and topic list.
- [ ] Subforum descriptions.

# Nice to have

- [ ] Convert datetimes on forum materialization to `time` element?
- [ ] Convert to using Ox rather than using string interp?
- [ ] Highlight post based on location.hash?
