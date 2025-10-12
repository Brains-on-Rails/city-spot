RSpec.describe "Places", type: :request do

  describe "GET new_place" do
    before do
      get new_place_path
    end
    it "returns http success" do
      expect(response).to have_http_status(:success)
    end

    it "renders form" do
      expect(response.body).to include("<form")
    end

    it "includes stimulus map controller" do
      expect(response.body).to include("data-controller=\"map\"")
    end

    it "includes stimulus uploads controller" do
      expect(response.body).to include("data-controller=\"uploads\"")
    end

    it "includes form_id for stimulus controller" do
      expect(response.body).to match(/data-uploads-form-id-value="[\w\-]+"/)
    end

    it "includes uploads_token for stimulus controller" do
      expect(response.body).to match(/data-uploads-uploads-token-value="[\w\-]+"/)
    end

    it "includes model name for stimulus controller" do
      expect(response.body).to match(/data-uploads-model-name-value="place"/)
    end

    it "includes uploads url for stimulus controller" do
      expect(response.body).to match(/data-uploads-uploads-url-value="[^"]+"/)
    end

    it "includes csrf token for stimulus controller" do
      expect(response.body).to match(/data-uploads-csrf-token-value="[\w\-]+"/)
    end
  end

  describe "POST places" do
    let(:valid_params) do
      {
        name: "new place",
        description: "desc desc",
        latitude: 1.20,
        longitude: 39.23
      }
    end

    let(:invalid_params) do
      {
        name: "",
        description: "desc desc",
        latitude: 1.20
      }
    end

    let!(:user) { User.create!(email: "test@example.com", name: "Test User") }

    it "redirect on create a place" do
      post places_path, params: { place: valid_params }
      expect(response).to redirect_to(root_path)
    end

    it "creates a place with correct creator" do
      expect {
        post places_path, params: { place: valid_params }
      }.to change(Place, :count).by(1)
      expect(Place.last.creator).to eq(user)
    end

    it "does not create a place with invalid params" do
      expect {
        post places_path, params: { place: invalid_params }
      }.to change(Place, :count).by(0)
      expect(response.body).to include("<form")
    end

    describe "ATTACHING IMAGES" do

      let(:token) { PlaceUploadToken.create!(expires_at: 1.hour.from_now) }
      let(:file) { fixture_file_upload("spec/fixtures/images/test.png", "image/png") }

      it "attaches image to place" do
        post uploads_path, params: { file: file, token: token.token }
        signed_id = JSON.parse(response.body)["signed_id"]
        expect(signed_id).to be_present
        expect {
          post places_path, params: { place: valid_params.merge(images: [signed_id]) }
        }.to change(Place, :count).by(1)
        place = Place.last
        expect(place.images.attached?).to be true
        expect(place.images.first.signed_id).to eq(signed_id)
      end

      it "attaches many images to place" do
        with_temp_images(count: 3, size_in_mb: 0.1) do |paths, name, content_type|
          signed_ids = []
          paths.each do |path|
            post uploads_path, params: { file: fixture_file_upload(path, content_type), token: token.token }
            signed_ids << JSON.parse(response.body)["signed_id"]
          end
          expect {
            post places_path, params: { place: valid_params.merge(images: signed_ids) }
          }.to change(Place, :count).by(1)
          place = Place.last
          expect(place.images.attached?).to be true
          expect(place.images.count).to eq(3)
          expect(place.images.map(&:signed_id)).to match_array(signed_ids)
        end
      end
    end

    describe "POST places (Turbo Stream)" do
      let(:headers) do
        { "Accept" => "text/vnd.turbo-stream.html" }
      end
      it "renders turbo stream response for invalid params" do
        expect {
          post places_path, params: { place: invalid_params }, headers: headers
        }.to change(Place, :count).by(0)
        expect(response.content_type).to include("text/vnd.turbo-stream.html")
        expect(response.body).to include("errors_for")
      end
    end
  end
end
