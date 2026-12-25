require "spec_helper"
require "support/active_record"

app_require "helpers/utils"

describe Utils do
  describe ".get_titlehash" do
    it "ignores case, spacing and punctuation" do
      expect(Utils.get_titlehash("Hello, World!")).to eq(Utils.get_titlehash("hello world"))
    end

    it "gives different titles different hashes" do
      expect(Utils.get_titlehash("Hello World")).not_to eq(Utils.get_titlehash("Goodbye World"))
    end

    it "returns a SHA-256 hex digest" do
      expect(Utils.get_titlehash("Hello World")).to match(/\A[0-9a-f]{64}\z/)
    end

    it "copes with titles that are already normalised" do
      expect(Utils.get_titlehash("hello")).to eq(Digest::SHA2.new(256).hexdigest("hello"))
    end
  end

  describe ".get_entry_path" do
    it "returns the part of a url after the domain" do
      expect(Utils.get_entry_path("https://example.com/posts/1")).to eq("posts/1")
    end

    it "returns ids that are not urls unchanged" do
      expect(Utils.get_entry_path("tag-1234")).to eq("tag-1234")
    end

    it "passes nil and empty ids through" do
      expect(Utils.get_entry_path(nil)).to be_nil
      expect(Utils.get_entry_path("")).to eq("")
    end
  end

  describe ".get_domain" do
    it "creates a domain row the first time a domain is seen" do
      match, domains = Utils.get_domain("https://example.com/posts/1", {})

      domain = Domain.find_by!(domain: "https://example.com")
      expect(domain.ssl).to be true
      expect(domain.http).to be true
      expect(match).to include("id" => domain.id, url: "posts/1", full: "https://example.com/posts/1")
      expect(domains.keys).to eq(["https://example.com"])
    end

    it "records plain http domains as not ssl" do
      Utils.get_domain("http://example.org/a", {})

      expect(Domain.find_by!(domain: "http://example.org").ssl).to be false
    end

    it "reuses a cached domain without touching the database" do
      cache = { "https://example.com" => [{ "id" => 42, "domain" => "https://example.com" }] }

      expect(Domain).not_to receive(:create_with)
      match, domains = Utils.get_domain("https://example.com/posts/2", cache)

      expect(match).to include("id" => 42, url: "posts/2")
      expect(domains).to eq(cache)
    end

    it "reuses an existing row that is missing from the cache" do
      existing = Domain.create!(domain: "https://example.com", ssl: true, http: true)

      match, = Utils.get_domain("https://example.com/posts/3", {})

      expect(match["id"]).to eq(existing.id)
      expect(Domain.where(domain: "https://example.com").count).to eq(1)
    end

    it "does not create a domain for a blank url" do
      match, domains = Utils.get_domain(nil, {})

      expect(match).to eq("id" => 0, url: nil, full: nil)
      expect(domains).to eq({})
      expect(Domain.count).to eq(0)
    end

    it "treats quotes in a url as data" do
      hostile = "https://example.com');DROP TABLE domains;--/x"

      expect { Utils.get_domain(hostile, {}) }.not_to raise_error
      expect(Domain.count).to eq(1)
    end
  end
end
