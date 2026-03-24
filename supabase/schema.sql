-- ============================================================
-- SCHEMA SUPABASE - Application CoCar
-- Copiez ce script dans l'éditeur SQL de votre dashboard Supabase
-- Dashboard → SQL Editor → New query → Coller → Run
-- ============================================================

-- Extension UUID
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- 1. TABLE PROFILES (extension de auth.users de Supabase)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  phone TEXT,
  role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
  avatar TEXT,
  bio TEXT,
  is_verified BOOLEAN DEFAULT FALSE,
  rating NUMERIC(3,2) DEFAULT 0,
  total_rides INTEGER DEFAULT 0,
  total_trips_as_driver INTEGER DEFAULT 0,
  total_trips_as_passenger INTEGER DEFAULT 0,
  credibility_points INTEGER DEFAULT 100,
  total_positive_points INTEGER DEFAULT 0,
  total_negative_points INTEGER DEFAULT 0,
  verification_status TEXT DEFAULT 'unverified',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 2. TABLE USER_VEHICLES (véhicules des utilisateurs)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.user_vehicles (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  registration_number TEXT UNIQUE NOT NULL,
  brand TEXT NOT NULL,
  model TEXT,
  color TEXT NOT NULL,
  year INTEGER,
  seats INTEGER DEFAULT 4,
  is_default BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 3. TABLE USER_VEHICLE_PHOTOS
-- ============================================================
CREATE TABLE IF NOT EXISTS public.user_vehicle_photos (
  id BIGSERIAL PRIMARY KEY,
  vehicle_id BIGINT REFERENCES public.user_vehicles(id) ON DELETE CASCADE NOT NULL,
  photo_url TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 4. TABLE TRIPS (trajets)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.trips (
  id BIGSERIAL PRIMARY KEY,
  driver_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  vehicle_id BIGINT REFERENCES public.user_vehicles(id) ON DELETE CASCADE NOT NULL,
  departure_city TEXT NOT NULL,
  departure_address TEXT NOT NULL,
  departure_lat NUMERIC(10,8),
  departure_lng NUMERIC(11,8),
  arrival_city TEXT NOT NULL,
  arrival_address TEXT NOT NULL,
  arrival_lat NUMERIC(10,8),
  arrival_lng NUMERIC(11,8),
  departure_date DATE NOT NULL,
  departure_time TIME NOT NULL,
  estimated_arrival_time TIME,
  available_seats INTEGER NOT NULL,
  total_seats INTEGER NOT NULL,
  price_per_seat INTEGER NOT NULL,
  description TEXT,
  luggage_allowed BOOLEAN DEFAULT TRUE,
  pets_allowed BOOLEAN DEFAULT FALSE,
  smoking_allowed BOOLEAN DEFAULT FALSE,
  music_allowed BOOLEAN DEFAULT TRUE,
  air_conditioning BOOLEAN DEFAULT TRUE,
  status TEXT NOT NULL DEFAULT 'pending' 
    CHECK (status IN ('pending','confirmed','in_progress','completed','cancelled')),
  cancellation_reason TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS trips_search_idx ON public.trips(departure_city, arrival_city, departure_date);
CREATE INDEX IF NOT EXISTS trips_status_idx ON public.trips(status);
CREATE INDEX IF NOT EXISTS trips_driver_idx ON public.trips(driver_id);

-- ============================================================
-- 5. TABLE BOOKINGS (réservations)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.bookings (
  id BIGSERIAL PRIMARY KEY,
  trip_id BIGINT REFERENCES public.trips(id) ON DELETE CASCADE NOT NULL,
  passenger_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  seats_booked INTEGER NOT NULL DEFAULT 1,
  total_price INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending','confirmed','rejected','cancelled','completed','in_progress')),
  message TEXT,
  driver_response TEXT,
  pickup_point TEXT,
  dropoff_point TEXT,
  passenger_code INTEGER,
  cancellation_reason TEXT,
  driver_confirmed_departure BOOLEAN DEFAULT FALSE,
  passenger_confirmed_departure BOOLEAN DEFAULT FALSE,
  trip_started BOOLEAN DEFAULT FALSE,
  passenger_no_show BOOLEAN DEFAULT FALSE,
  driver_no_show BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(trip_id, passenger_id)
);

CREATE INDEX IF NOT EXISTS bookings_trip_idx ON public.bookings(trip_id);
CREATE INDEX IF NOT EXISTS bookings_passenger_idx ON public.bookings(passenger_id);

-- ============================================================
-- 6. TABLE PAYMENTS
-- ============================================================
CREATE TABLE IF NOT EXISTS public.payments (
  id BIGSERIAL PRIMARY KEY,
  booking_id BIGINT REFERENCES public.bookings(id) ON DELETE CASCADE NOT NULL,
  payer_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  amount INTEGER NOT NULL,
  currency TEXT DEFAULT 'XAF',
  payment_method TEXT NOT NULL DEFAULT 'cash'
    CHECK (payment_method IN ('cash','mobile_money','card','orange_money','mtn_money')),
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending','processing','completed','failed','refunded')),
  transaction_id TEXT UNIQUE,
  phone_number TEXT,
  escrow_released BOOLEAN DEFAULT FALSE,
  escrow_released_at TIMESTAMPTZ,
  paid_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 7. TABLE WALLETS
-- ============================================================
CREATE TABLE IF NOT EXISTS public.wallets (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE UNIQUE NOT NULL,
  balance BIGINT DEFAULT 0,
  pending_balance BIGINT DEFAULT 0,
  currency TEXT DEFAULT 'XAF',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 8. TABLE WALLET_TRANSACTIONS
-- ============================================================
CREATE TABLE IF NOT EXISTS public.wallet_transactions (
  id BIGSERIAL PRIMARY KEY,
  wallet_id BIGINT REFERENCES public.wallets(id) ON DELETE CASCADE NOT NULL,
  payment_id BIGINT REFERENCES public.payments(id) ON DELETE SET NULL,
  booking_id BIGINT REFERENCES public.bookings(id) ON DELETE SET NULL,
  type TEXT NOT NULL
    CHECK (type IN ('deposit','withdrawal','escrow_in','escrow_release','escrow_refund','penalty','commission','bonus')),
  amount BIGINT NOT NULL,
  balance_after BIGINT NOT NULL,
  description TEXT,
  metadata JSONB,
  reference TEXT UNIQUE NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS wallet_transactions_wallet_idx ON public.wallet_transactions(wallet_id, created_at DESC);

-- ============================================================
-- 9. TABLE RATINGS (évaluations)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.ratings (
  id BIGSERIAL PRIMARY KEY,
  trip_id BIGINT REFERENCES public.trips(id) ON DELETE CASCADE NOT NULL,
  rater_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  rated_user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment TEXT,
  rating_type TEXT NOT NULL CHECK (rating_type IN ('driver','passenger')),
  punctuality SMALLINT,
  communication SMALLINT,
  comfort SMALLINT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(trip_id, rater_id, rated_user_id)
);

-- ============================================================
-- 10. TABLE NOTIFICATIONS
-- ============================================================
CREATE TABLE IF NOT EXISTS public.notifications (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  type TEXT NOT NULL,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  data JSONB,
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS notifications_user_idx ON public.notifications(user_id, created_at DESC);

-- ============================================================
-- 11. TABLE CONVERSATIONS
-- ============================================================
CREATE TABLE IF NOT EXISTS public.conversations (
  id BIGSERIAL PRIMARY KEY,
  trip_id BIGINT REFERENCES public.trips(id) ON DELETE CASCADE,
  type TEXT DEFAULT 'trip' CHECK (type IN ('trip','support')),
  subject TEXT,
  last_message_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Table pivot participants conversation
CREATE TABLE IF NOT EXISTS public.conversation_user (
  id BIGSERIAL PRIMARY KEY,
  conversation_id BIGINT REFERENCES public.conversations(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  last_read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(conversation_id, user_id)
);

-- ============================================================
-- 12. TABLE MESSAGES
-- ============================================================
CREATE TABLE IF NOT EXISTS public.messages (
  id BIGSERIAL PRIMARY KEY,
  conversation_id BIGINT REFERENCES public.conversations(id) ON DELETE CASCADE NOT NULL,
  sender_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  content TEXT NOT NULL,
  type TEXT DEFAULT 'text' CHECK (type IN ('text','image','system')),
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS messages_conversation_idx ON public.messages(conversation_id, created_at ASC);

-- ============================================================
-- TRIGGERS
-- ============================================================

-- Trigger: créer le profil automatiquement après inscription
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, name, email)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'name', split_part(NEW.email, '@', 1)),
    NEW.email
  );
  -- Créer le wallet automatiquement
  INSERT INTO public.wallets (user_id) VALUES (NEW.id);
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Trigger: mettre à jour updated_at automatiquement
CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER profiles_updated_at BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
CREATE TRIGGER trips_updated_at BEFORE UPDATE ON public.trips
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
CREATE TRIGGER bookings_updated_at BEFORE UPDATE ON public.bookings
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
CREATE TRIGGER payments_updated_at BEFORE UPDATE ON public.payments
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
CREATE TRIGGER wallets_updated_at BEFORE UPDATE ON public.wallets
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
CREATE TRIGGER user_vehicles_updated_at BEFORE UPDATE ON public.user_vehicles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- Trigger: décrémenter les places disponibles lors d'une réservation confirmée
CREATE OR REPLACE FUNCTION public.update_trip_seats()
RETURNS TRIGGER AS $$
BEGIN
  -- Quand une réservation est confirmée, réduire les places
  IF NEW.status = 'confirmed' AND OLD.status = 'pending' THEN
    UPDATE public.trips
    SET available_seats = available_seats - NEW.seats_booked
    WHERE id = NEW.trip_id AND available_seats >= NEW.seats_booked;
  END IF;
  -- Quand une réservation est annulée/rejetée depuis confirmed, rendre les places
  IF (NEW.status = 'cancelled' OR NEW.status = 'rejected') AND OLD.status = 'confirmed' THEN
    UPDATE public.trips
    SET available_seats = available_seats + NEW.seats_booked
    WHERE id = NEW.trip_id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER bookings_update_seats
  AFTER UPDATE ON public.bookings
  FOR EACH ROW EXECUTE FUNCTION public.update_trip_seats();

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_vehicles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_vehicle_photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trips ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wallets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wallet_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ratings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversation_user ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

-- PROFILES
CREATE POLICY "Profiles publics en lecture" ON public.profiles FOR SELECT USING (true);
CREATE POLICY "Utilisateur modifie son profil" ON public.profiles FOR UPDATE USING (auth.uid() = id);

-- USER_VEHICLES
CREATE POLICY "Véhicules publics en lecture" ON public.user_vehicles FOR SELECT USING (true);
CREATE POLICY "Propriétaire gère ses véhicules" ON public.user_vehicles
  FOR ALL USING (auth.uid() = user_id);

-- USER_VEHICLE_PHOTOS
CREATE POLICY "Photos véhicules publiques" ON public.user_vehicle_photos FOR SELECT USING (true);
CREATE POLICY "Propriétaire gère photos véhicule" ON public.user_vehicle_photos
  FOR ALL USING (
    auth.uid() = (SELECT user_id FROM public.user_vehicles WHERE id = vehicle_id)
  );

-- TRIPS
CREATE POLICY "Trajets publics en lecture" ON public.trips FOR SELECT USING (true);
CREATE POLICY "Conducteur crée ses trajets" ON public.trips FOR INSERT WITH CHECK (auth.uid() = driver_id);
CREATE POLICY "Conducteur modifie ses trajets" ON public.trips FOR UPDATE USING (auth.uid() = driver_id);
CREATE POLICY "Conducteur supprime ses trajets" ON public.trips FOR DELETE USING (auth.uid() = driver_id);

-- BOOKINGS
CREATE POLICY "Passager voit ses réservations" ON public.bookings
  FOR SELECT USING (auth.uid() = passenger_id OR
    auth.uid() = (SELECT driver_id FROM public.trips WHERE id = trip_id));
CREATE POLICY "Passager crée une réservation" ON public.bookings
  FOR INSERT WITH CHECK (auth.uid() = passenger_id);
CREATE POLICY "Mise à jour réservation (passager ou conducteur)" ON public.bookings
  FOR UPDATE USING (
    auth.uid() = passenger_id OR
    auth.uid() = (SELECT driver_id FROM public.trips WHERE id = trip_id)
  );

-- PAYMENTS
CREATE POLICY "Paiements visibles par payeur et conducteur" ON public.payments
  FOR SELECT USING (
    auth.uid() = payer_id OR
    auth.uid() = (SELECT driver_id FROM public.trips t
                  JOIN public.bookings b ON b.trip_id = t.id
                  WHERE b.id = booking_id LIMIT 1)
  );
CREATE POLICY "Passager crée un paiement" ON public.payments
  FOR INSERT WITH CHECK (auth.uid() = payer_id);
CREATE POLICY "Mise à jour paiement" ON public.payments
  FOR UPDATE USING (auth.uid() = payer_id);

-- WALLETS
CREATE POLICY "Wallet visible par son propriétaire" ON public.wallets
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Wallet modifiable par son propriétaire" ON public.wallets
  FOR UPDATE USING (auth.uid() = user_id);

-- WALLET_TRANSACTIONS
CREATE POLICY "Transactions visibles par le propriétaire du wallet" ON public.wallet_transactions
  FOR SELECT USING (
    auth.uid() = (SELECT user_id FROM public.wallets WHERE id = wallet_id)
  );
CREATE POLICY "Insertion transactions" ON public.wallet_transactions
  FOR INSERT WITH CHECK (
    auth.uid() = (SELECT user_id FROM public.wallets WHERE id = wallet_id)
  );

-- RATINGS
CREATE POLICY "Notes publiques en lecture" ON public.ratings FOR SELECT USING (true);
CREATE POLICY "Utilisateur crée une note" ON public.ratings
  FOR INSERT WITH CHECK (auth.uid() = rater_id);

-- NOTIFICATIONS
CREATE POLICY "Notifications personnelles" ON public.notifications
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Marquer notification lue" ON public.notifications
  FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Créer notification" ON public.notifications
  FOR INSERT WITH CHECK (true);

-- CONVERSATIONS
CREATE POLICY "Conversations des participants" ON public.conversations
  FOR SELECT USING (
    id IN (SELECT conversation_id FROM public.conversation_user WHERE user_id = auth.uid())
  );
CREATE POLICY "Créer une conversation" ON public.conversations FOR INSERT WITH CHECK (true);
CREATE POLICY "Mettre à jour conversation" ON public.conversations
  FOR UPDATE USING (
    id IN (SELECT conversation_id FROM public.conversation_user WHERE user_id = auth.uid())
  );

-- CONVERSATION_USER
CREATE POLICY "Participants visibles" ON public.conversation_user
  FOR SELECT USING (
    conversation_id IN (SELECT conversation_id FROM public.conversation_user WHERE user_id = auth.uid())
  );
CREATE POLICY "Ajouter participant" ON public.conversation_user FOR INSERT WITH CHECK (true);
CREATE POLICY "Mettre à jour participation" ON public.conversation_user
  FOR UPDATE USING (auth.uid() = user_id);

-- MESSAGES
CREATE POLICY "Messages des participants" ON public.messages
  FOR SELECT USING (
    conversation_id IN (SELECT conversation_id FROM public.conversation_user WHERE user_id = auth.uid())
  );
CREATE POLICY "Envoyer un message" ON public.messages
  FOR INSERT WITH CHECK (
    auth.uid() = sender_id AND
    conversation_id IN (SELECT conversation_id FROM public.conversation_user WHERE user_id = auth.uid())
  );

-- ============================================================
-- STORAGE BUCKETS
-- ============================================================

-- Bucket pour les avatars
INSERT INTO storage.buckets (id, name, public) VALUES ('avatars', 'avatars', true)
ON CONFLICT DO NOTHING;

-- Bucket pour les photos de véhicules
INSERT INTO storage.buckets (id, name, public) VALUES ('vehicles', 'vehicles', true)
ON CONFLICT DO NOTHING;

-- Policies Storage
CREATE POLICY "Avatar public" ON storage.objects FOR SELECT USING (bucket_id = 'avatars');
CREATE POLICY "Upload avatar" ON storage.objects FOR INSERT WITH CHECK (
  bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]
);
CREATE POLICY "Modifier avatar" ON storage.objects FOR UPDATE USING (
  bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]
);
CREATE POLICY "Supprimer avatar" ON storage.objects FOR DELETE USING (
  bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]
);

CREATE POLICY "Photos véhicule publiques" ON storage.objects FOR SELECT USING (bucket_id = 'vehicles');
CREATE POLICY "Upload photo véhicule" ON storage.objects FOR INSERT WITH CHECK (
  bucket_id = 'vehicles' AND auth.uid() IS NOT NULL
);
CREATE POLICY "Supprimer photo véhicule" ON storage.objects FOR DELETE USING (
  bucket_id = 'vehicles' AND auth.uid() IS NOT NULL
);

-- ============================================================
-- REALTIME (activer les publications temps réel)
-- ============================================================
ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE public.bookings;
ALTER PUBLICATION supabase_realtime ADD TABLE public.conversations;
