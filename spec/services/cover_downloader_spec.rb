require "rails_helper"

RSpec.describe CoverDownloader do
  let(:jpeg) { file_fixture("cover.jpg").binread }

  before { allow(Resolv).to receive(:getaddresses).and_return([ "93.184.216.34" ]) }

  it "télécharge une image en HTTPS" do
    stub_request(:get, "https://covers.example.org/1.jpg").to_return(body: jpeg)
    image = described_class.call("https://covers.example.org/1.jpg")
    expect(image).to include(content_type: "image/jpeg", filename: "cover.jpg")
    expect(image[:io].read.bytesize).to eq(jpeg.bytesize)
  end

  it "suit une redirection" do
    stub_request(:get, "https://covers.example.org/1.jpg").to_return(status: 302, headers: { "Location" => "/real.jpg" })
    stub_request(:get, "https://covers.example.org/real.jpg").to_return(body: jpeg)
    expect(described_class.call("https://covers.example.org/1.jpg")[:content_type]).to eq("image/jpeg")
  end

  it "refuse le HTTP simple" do
    expect { described_class.call("http://covers.example.org/1.jpg") }.to raise_error(described_class::Failed, /HTTPS/)
  end

  %w[127.0.0.1 10.0.0.5 192.168.1.1 169.254.169.254 ::1 ::ffff:127.0.0.1 0.0.0.0].each do |address|
    it "refuse une adresse interne (#{address})" do
      allow(Resolv).to receive(:getaddresses).and_return([ address ])
      expect { described_class.call("https://evil.example.org/x.jpg") }.to raise_error(described_class::Failed, /non publique/)
    end
  end

  it "refuse ce qui n'est pas une image" do
    stub_request(:get, "https://covers.example.org/1.jpg").to_return(body: "<html>#{'x' * 2000}</html>")
    expect { described_class.call("https://covers.example.org/1.jpg") }.to raise_error(described_class::Failed, /pas une image/)
  end

  it "refuse l'image vide d'Open Library" do
    stub_request(:get, "https://covers.example.org/1.jpg").to_return(body: "GIF89a\x01\x00\x01\x00")
    expect { described_class.call("https://covers.example.org/1.jpg") }.to raise_error(described_class::Failed, /vide/)
  end

  it "refuse une image trop lourde" do
    stub_request(:get, "https://covers.example.org/1.jpg").to_return(body: jpeg + ("x" * 5.megabytes))
    expect { described_class.call("https://covers.example.org/1.jpg") }.to raise_error(described_class::Failed, /trop lourde/)
  end
end
