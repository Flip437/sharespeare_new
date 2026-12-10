module BookLookupStubs
  GOOGLE = %r{\Ahttps://www\.googleapis\.com/books/v1/volumes}
  OPEN_LIBRARY = %r{\Ahttps://openlibrary\.org/api/books}

  def stub_google_books(body: nil, status: 200)
    stub_request(:get, GOOGLE).to_return(status:, body: body || { totalItems: 0 }.to_json,
                                         headers: { "Content-Type" => "application/json" })
  end

  def stub_open_library(body: nil, status: 200)
    stub_request(:get, OPEN_LIBRARY).to_return(status:, body: body || "{}",
                                               headers: { "Content-Type" => "application/json" })
  end

  def fixture_json(name)
    file_fixture(name).read
  end
end

RSpec.configure do |config|
  config.include BookLookupStubs
end
