# margaret

This is a personal fork of [Stringer](https://github.com/stringer-rss/stringer), the self-hosted, anti-social RSS reader.

It was a COVID/lockdown era project (2021) which I've recently decided to add to Github. I ran it for a few years on a home server, and as such totally missed out on the algorithm-based feed phenomenon. There are many modifications to make it work -exactly- to my specifications. I figured if I'm going to rage-create a Google Reader alternative, I might as well make it just how I like it.  So it's as customized of a project as you're going to get. 

Customizations include workflows that dedupe feed entries, tagging, a *very* simple search feature, and the ability to add notes both to a specific post and in a sidebar (you know how you get ideas and drop it on a sticky note on your desktop (virtual or physical) and then forget about it...this was meant to contain that mess in its own sandbox.)

We were already at home by virtue of the lockdown, so no option but to go big, which is why you'll see features that don't make sense for the average blog feed. I eventually expanded the tool to import scholarly articles from academic journal feeds, which often cross publish to multiple different channels. That's where the bulk management and title dedupe came in really handy. 

It is a hobby project. It works for one person on a home network and has not been hardened beyond that.

Who is "Margaret"?
She's coming for you: https://xkcd.com/1544/


## What is different from the original Stringer (circa 2021)

- **Cross post de-duplication.** Each story title is hashed on import. When a second feed carries a story with the same title, it is folded into the first one, which records the extra feed, link and categories.
- **Notes and tags on stories.** Each story can carry a free-text note, tags and the categories supplied by its feed.
- **Side notes.** A notepad in the side bar for jotting things down while reading, optionally linked to the stories that prompted them.
- **Search.** Search story titles from a panel in the side bar.
- **Per-feed fetch settings.** Each feed's edit page can pause it, set a minimum number of minutes between fetches for smaller hosts, and switch permalink or entry-id de-duplication off. Paused feeds are skipped by every fetch route and marked in the feed list. The same page has the button to delete a feed and its stories.
- **Bulk mark as read.** Stories cleared in bulk are flagged separately from ones that were actually opened.
- **Wider import window.** A newly added feed imports up to a year of back stories; later fetches look back 100 days.
- **RDF feed support**, for the older feeds that still publish it.

Everything else (the reading views, keyboard shortcuts, OPML import and export, the Fever API clone) is upstream Stringer.

## Screenshots

Click any image to open it at full size.

### Unread stories and navigation

![Unread stories and navigation](screenshots/News%20and%20Navigation.png)

### A single feed

![A single feed](screenshots/Single%20Feed%20View.png)

### Story tools

![Story tools](screenshots/Post%20Tools.png)

### Side notes and search

![Side notes and search](screenshots/Notes%20and%20Simple%20Search.png)

### Feed list

![Feed list](screenshots/Feed%20List%20View.png)

### Feed settings

![Feed settings](screenshots/Manage%20Feed.png)

## Requirements

- Ruby 3.2 (3.2.2 or a later 3.2.x)
- PostgreSQL
- Bundler

*PostgreSQL is required. Unlike upstream, SQLite is not supported, because tags, categories and cross-post links are stored in array columns and search uses `pg_search`.

## Setup

Configuration comes from environment variables. [.env.example](.env.example) lists them; the app does not load a `.env` file itself, so export them in your shell or process manager.

```sh
export DATABASE_URL=postgres://USER:PASSWORD@localhost:5432/margaret
export SECRET_TOKEN=$(ruby -rsecurerandom -e 'puts SecureRandom.hex(32)')

bundle install
bundle exec rake db:migrate
bundle exec rackup -p 9393
```

Open `http://localhost:9393`. The first visit asks you to choose a password; after that you can add feeds or import an OPML file.

### Fetching feeds

Feeds are fetched by rake tasks, which you can run by hand or from cron:

| Task | What it does |
|---|---|
| `rake fetch_feeds` | Fetch every feed now |
| `rake lazy_fetch` | Queue a fetch of every feed as background jobs |
| `rake work_jobs` | Work the background job queue |
| `rake fetch_feed[ID]` | Fetch a single feed |
| `rake cleanup_old_stories[DAYS]` | Delete read, unstarred stories older than `DAYS` (default 30) |
| `rake change_password` | Change the login password |

### Fever API

The Fever API clone from Stringer is still there, so mobile clients compatible with Fever can connect:

```
Server:   http://your-host/fever
Email:    stringer
Password: your password
```

The login name is still `stringer`. It is part of how the API key is derived, so renaming it would invalidate existing keys.

### Keyboard shortcuts

Press `?` in the app for the full list. The main ones are `j`/`k` for next and previous story, `o` to open, `m` to toggle read, `s` to star, and `shift`+`a` to mark everything as read.

## Development

The specs need a Postgres database of their own:

```sh
export TEST_DATABASE_URL=postgres://USER:PASSWORD@localhost:5432/margaret_test
bundle exec rspec
```

`bundle exec racksh` opens a console with the app loaded.

The specs also run on every push through GitHub Actions ([ci.yml](.github/workflows/ci.yml)), which builds the Docker image as well.

## Deployment

In production the app runs under `unicorn` with `RACK_ENV=production`, which also compresses the CSS and JavaScript.

- **Docker:** [docs/docker.md](docs/docker.md). `docker compose up -d --build` starts the app, a Postgres database and a feed fetcher.
- **A Linux server:** [docs/VPS.md](docs/VPS.md).
- **Heroku:** [docs/Heroku.md](docs/Heroku.md).

## Roadmap

Things I meant to get to, roughly in the order that mattered to me at the time:

**Reading**

- [ ] A reading list, separate from starred, which was intended to mean: "read this properly tonight", and not just "keep this, it's interesting"
- [ ] Sort order that puts unread stories first by date, with read ones at the bottom
- [ ] Open stories inline, in the page
- [ ] Related articles
- [ ] Hide very old stories from the lists without deleting them, except where they have notes
- [ ] Filter out stories by language
- [ ] Rank stories by likely interest, learned from reading patterns

**Notes, tags and search**

- [ ] Edit existing notes
- [ ] Search by category and tag, and in story bodies
- [ ] Normalise categories to lower case on import

**Feeds and de-duplication**

- [ ] Treat a cross-posted story as one entity drawn from the first feed that logged it, with references to the others
- [ ] Show cross-post links on the story page
- [ ] Feed groups
- [ ] Fetch updates without needing a logged-in session

**Housekeeping**

- [ ] Automated database backups
- [ ] A layout that works on an iPad
- [ ] Move off Bootstrap 2 and Underscore 1.4, which are both long out of date

## Credits

margaret is built on [Stringer](https://github.com/stringer-rss/stringer) by Matt Swanson, Victor Koronen and its contributors. The feed handling is [`feedjira`](https://github.com/feedjira/feedjira) and [`feedbag`](https://github.com/dwillis/feedbag); the interface is [Bootstrap](https://getbootstrap.com) and [Flat UI](http://designmodo.github.io/Flat-UI/).

- **Icons in the interface:** [Font Awesome Free](https://fontawesome.com) 5.15.2. Icons CC BY 4.0, fonts SIL OFL 1.1, code MIT.
- **Icons in `app/assets/fonts`:** from [the Noun Project](https://thenounproject.com), CC BY 3.0, by Three Six Five, Darrin Loeliger, Liliane Lass Erbe, Hea Poh Lin, Gacem Tachfin, Gamma Designs, Vectors Point, DinosoftLab, mikicon, suhyeon Jung and Heztasia. [CREDITS.md](app/assets/fonts/CREDITS.md) lists which icon is whose.
- **Lato font:** Copyright &copy; 2010-2011 tyPoland Lukasz Dziedzic. [SIL Open Font License 1.1](http://scripts.sil.org/OFL).

## License

MIT, the same as Stringer. See [LICENSE](LICENSE).
