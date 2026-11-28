# frozen_string_literal: true

class Rack::Attack
  ### Configure Cache ###

  # If you don't want to use Rails.cache (Rack::Attack's default), then
  # configure it here.
  #
  # Note: The store is only used for throttling (not blocklisting and
  # safelisting). It must implement .increment and .write like
  # ActiveSupport::Cache::Store

  # Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

  ### Throttle Spammy Clients ###

  # If any single client IP is making tons of requests, then they're
  # probably malicious or a poorly-configured scraper. Either way, they
  # don't deserve to hog all of the app server's CPU. Cut them off!
  #
  # Note: If you're serving assets through rack, those requests may be
  # counted by rack-attack and this throttle may be activated too
  # quickly. If so, enable the condition to exclude them from tracking.

  # Throttle all requests by IP (60rpm)
  #
  # Key: "track::attack:#{Time.now.to_i/:period}:req/ip:#{req.ip}"
  throttle("req/ip", limit: 300, period: 5.minutes) do |req|
    req.ip # unless req.path.start_with?('/assets')
  end

  ### Prevent Brute-Force Login Attacks ###

  # The most common brute-force login attack is a brute-force password
  # attack where an attacker simply tries a large number of emails and
  # passwords to see if any credentials match.
  #
  # Another common method of attack is to use a swarm of computers with
  # different IPs to try brute-forcing a password for a specific account.

  # Throttle POST requests to /login by IP address
  #
  # Key: "rack::attack:#{Time.now.to_i/:period}:logins/ip:#{req.ip}"
  throttle("logins/ip", limit: 5, period: 20.seconds) do |req|
    if req.path == "/users/sign_in" && req.post?
      req.ip
    end
  end

  ### Bound the anonymous XDSM endpoint (wop show) ###

  # POST /api/v1/analyses.xdsm (or ?format=xdsm), possibly under relative_url_root.
  # Only the query string is read: the body must not be parsed here.
  def self.xdsm_request?(req)
    req.post? &&
      (req.path.end_with?("/api/v1/analyses.xdsm") ||
       (req.path.end_with?("/api/v1/analyses") && req.GET["format"] == "xdsm"))
  end

  def self.xdsm_limits
    Rails.configuration.x.xdsm_limits
  end

  # Reject large bodies before Rails parses them (unknown length is rejected too)
  blocklist("xdsm/body_size") do |req|
    xdsm_request?(req) && (req.content_length.nil? || req.content_length.to_i > xdsm_limits[:max_body_bytes])
  end

  throttle("xdsm/ip", limit: proc { xdsm_limits[:requests_per_minute] }, period: 1.minute) do |req|
    req.ip if xdsm_request?(req)
  end

  self.blocklisted_responder = lambda do |req|
    if req.env["rack.attack.matched"] == "xdsm/body_size"
      message = "XDSM request body should not exceed #{xdsm_limits[:max_body_bytes]} bytes"
      [413, { "content-type" => "application/json" }, [{ message: message }.to_json]]
    else
      [403, { "content-type" => "text/plain" }, ["Forbidden\n"]]
    end
  end

  # Track requests from a special user agent.
  track("wop") do |req|
    req.user_agent && req.user_agent.include?("wop")
  end

  # Supports optional limit and period, triggers the notification only when the limit is reached.
  # track("wop", limit: 6, period: 60) do |req|
  #   req.user_agent =~ /wop/
  # end

  # Track it using ActiveSupport::Notification
  ActiveSupport::Notifications.subscribe("track.rack_attack") do |name, start, finish, request_id, payload|
    req = payload[:request]
    req_matched =  req.env["rack.attack.matched"]
    if req_matched && req_matched.include?("wop")
      Rails.logger.info "wop : #{req.path}"
    end
  end

  ### Custom Throttle Response ###

  # By default, Rack::Attack returns an HTTP 429 for throttled responses,
  # which is just fine.
  #
  # If you want to return 503 so that the attacker might be fooled into
  # believing that they've successfully broken your app (or you just want to
  # customize the response), then uncomment these lines.
  # self.throttled_response = lambda do |env|
  #  [ 503,  # status
  #    {},   # headers
  #    ['']] # body
  # end
end
