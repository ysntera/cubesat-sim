classdef test_orbit_functions < matlab.unittest.TestCase
    %TEST_ORBIT_FUNCTIONS functions/ の関数ひとつひとつが正しく計算できているかを確かめる単体テスト
    %
    %   実行方法（MATLAB のコマンドウィンドウで）：
    %     results = runtests("tests/test_orbit_functions.m")
    %
    %   V-1 などの番号は、設計書 10章「確かめ方」の番号に対応する。

    properties (Constant)
        MU = 3.986004418e14;     % 地球の重力定数 [m^3/s^2]
        RE = 6378137;            % 地球の赤道半径 [m]
        J2 = 1.08262668e-3;      % J2 係数
        TROPICAL_YEAR = 365.2422; % 1太陽年 [日]
        KM = 1e3;                % 1 km [m]
    end

    methods (TestClassSetup)
        function add_project_paths(test_case)
            % プロジェクトを開かずに実行しても関数が見つかるよう、パスを一時的に足す
            root_dir = fileparts(fileparts(mfilename("fullpath")));
            test_case.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(root_dir, "functions")));
            test_case.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(root_dir, "scripts")));
        end
    end

    methods (Test)
        %% ---- V-1：周期 ----
        function test_v1_period_550km(test_case)
            % 高度 550 km の周期が 95.65 分 ± 0.5 分
            EXPECTED_MIN = 95.65;
            TOLERANCE_MIN = 0.5;
            period_min = orbit_period(test_case.RE + 550 * test_case.KM, test_case.MU) / 60;
            test_case.verifyEqual(period_min, EXPECTED_MIN, "AbsTol", TOLERANCE_MIN, ...
                sprintf("周期が %.2f 分で、目安の 95.65 分から外れています", period_min));
        end

        function test_period_and_sso_table(test_case)
            % 設計書 4.2節の参考表（高度ごとの周期・太陽同期の傾斜角）と一致するか
            altitudes_km   = [400,   500,   550,   600,   700];
            periods_min    = [92.56, 94.62, 95.65, 96.69, 98.77];
            sso_incs_deg   = [97.03, 97.40, 97.59, 97.79, 98.19];
            ROUNDING_TOL = 0.01;   % 表は小数第2位まで（四捨五入の分だけ許す）
            for k = 1:numel(altitudes_km)
                sma = test_case.RE + altitudes_km(k) * test_case.KM;
                test_case.verifyEqual(orbit_period(sma, test_case.MU) / 60, periods_min(k), ...
                    "AbsTol", ROUNDING_TOL, sprintf("高度 %d km の周期", altitudes_km(k)));
                inc_deg = rad2deg(sso_inclination(sma, test_case.MU, test_case.RE, ...
                    test_case.J2, test_case.TROPICAL_YEAR));
                test_case.verifyEqual(inc_deg, sso_incs_deg(k), "AbsTol", ROUNDING_TOL, ...
                    sprintf("高度 %d km の太陽同期の傾斜角", altitudes_km(k)));
            end
        end

        function test_sso_impossible_altitude_errors(test_case)
            % 高すぎて太陽同期にできない高度では、原因の分かるエラーが出る
            very_high_sma = test_case.RE + 10000 * test_case.KM;
            test_case.verifyError(@() sso_inclination(very_high_sma, test_case.MU, ...
                test_case.RE, test_case.J2, test_case.TROPICAL_YEAR), "sso_inclination:not_possible");
        end

        %% ---- 加速度 ----
        function test_two_body_accel(test_case)
            % J2 なしなら、大きさが μ/r^2 で地球の中心を向く
            r = [7000e3; 0; 0];
            accel = orbit_accel_j2(r, test_case.MU, test_case.RE, test_case.J2, false);
            test_case.verifyEqual(norm(accel), test_case.MU / 7000e3^2, "RelTol", 1e-12);
            test_case.verifyLessThan(accel(1), 0, "加速度が地球の中心を向いていません");
        end

        function test_j2_accel_equator(test_case)
            % 赤道上では、J2 で引っぱる力が 1 + (3/2) J2 (Re/r)^2 倍に強くなる
            r_mag = 7000e3;
            accel_2b = orbit_accel_j2([r_mag; 0; 0], test_case.MU, test_case.RE, test_case.J2, false);
            accel_j2 = orbit_accel_j2([r_mag; 0; 0], test_case.MU, test_case.RE, test_case.J2, true);
            expected_ratio = 1 + 1.5 * test_case.J2 * (test_case.RE / r_mag)^2;
            test_case.verifyEqual(norm(accel_j2) / norm(accel_2b), expected_ratio, "RelTol", 1e-12);
        end

        function test_accel_inside_earth_errors(test_case)
            test_case.verifyError(@() orbit_accel_j2([1e6; 0; 0], test_case.MU, ...
                test_case.RE, test_case.J2, true), "orbit_accel_j2:inside_earth");
        end

        %% ---- 太陽方向・恒星時 ----
        function test_sun_vector_near_equinox(test_case)
            % 2027-03-21 00:00 UTC は春分（3/20 ごろ）の直後なので、太陽はほぼ +x 方向
            jd = juliandate(datetime(2027, 3, 21, 0, 0, 0, "TimeZone", "UTC"));
            sun = sun_vector_eci(jd);
            test_case.verifyEqual(norm(sun), 1, "AbsTol", 1e-12, "単位ベクトルになっていません");
            declination_deg = asind(sun(3));
            right_ascension_deg = atan2d(sun(2), sun(1));
            test_case.verifyLessThan(abs(declination_deg), 1, "春分近くなのに赤緯が 0° から離れています");
            test_case.verifyLessThan(abs(right_ascension_deg), 2, "春分近くなのに赤経が 0° から離れています");
        end

        function test_sun_vector_summer_solstice(test_case)
            % 夏至（6/21 ごろ）では、太陽の赤緯は約 +23.4°
            jd = juliandate(datetime(2027, 6, 21, 12, 0, 0, "TimeZone", "UTC"));
            declination_deg = asind(sun_vector_eci(jd));
            test_case.verifyEqual(declination_deg(3), 23.44, "AbsTol", 0.1);
        end

        function test_gmst_reference_values(test_case)
            % J2000.0 では 280.46061837°（式の定義そのもの）
            test_case.verifyEqual(rad2deg(gmst_from_time(2451545.0)), 280.46061837, "AbsTol", 1e-9);
            % 教科書（Vallado, 例題3-5）：1992-08-20 12:14 UT1 → 152.578788°
            jd = 2448855.009722;
            test_case.verifyEqual(rad2deg(gmst_from_time(jd)), 152.578788, "AbsTol", 0.01);
        end

        %% ---- 座標変換 ----
        function test_eci_to_ecef_rotation(test_case)
            % 地球が 90° 回ると、宇宙に止まっている +x の点は、地球から見て経度 −90° に見える
            r_ecef = eci_to_ecef([1; 0; 0], pi / 2);
            test_case.verifyEqual(r_ecef, [0; -1; 0], "AbsTol", 1e-15);
            % 回転なので長さは変わらない
            r_eci = [1e6; 2e6; 3e6];
            test_case.verifyEqual(norm(eci_to_ecef(r_eci, 1.234)), norm(r_eci), "RelTol", 1e-14);
        end

        function test_ecef_to_latlon(test_case)
            alt = 550 * test_case.KM;
            [lat, lon, alt_out] = ecef_to_latlon([test_case.RE + alt; 0; 0], test_case.RE);
            test_case.verifyEqual([lat, lon, alt_out], [0, 0, alt], "AbsTol", 1e-6);
            % 北極の上空
            [lat, ~, ~] = ecef_to_latlon([0; 0; test_case.RE + alt], test_case.RE);
            test_case.verifyEqual(lat, pi / 2, "AbsTol", 1e-12);
        end

        function test_kepler_to_eci_circular(test_case)
            % 円軌道：|r| = a、|v| = √(μ/a)、r と v は直交、角運動量の向きが傾斜角と一致
            sma = test_case.RE + 550 * test_case.KM;
            inc = deg2rad(97.59);
            [r, v] = kepler_to_eci(sma, 0, inc, deg2rad(30), 0, deg2rad(45), test_case.MU);
            test_case.verifyEqual(norm(r), sma, "RelTol", 1e-12);
            test_case.verifyEqual(norm(v), sqrt(test_case.MU / sma), "RelTol", 1e-12);
            test_case.verifyEqual(dot(r, v), 0, "AbsTol", 1e-3);
            ang_mom = cross(r, v);
            test_case.verifyEqual(acos(ang_mom(3) / norm(ang_mom)), inc, "AbsTol", 1e-12);
        end

        function test_raan_from_ltan(test_case)
            % LTAN 12:00 なら昇交点は太陽の方向、18:00 なら太陽から +90°
            jd = juliandate(datetime(2027, 3, 21, 0, 0, 0, "TimeZone", "UTC"));
            sun = sun_vector_eci(jd);
            sun_ra = atan2(sun(2), sun(1));
            angle_diff = @(a, b) angle(exp(1i * (a - b)));   % 角度の差を −π〜π に直す
            test_case.verifyEqual(angle_diff(raan_from_ltan(12, jd), sun_ra), 0, "AbsTol", 1e-12);
            test_case.verifyEqual(angle_diff(raan_from_ltan(18, jd), sun_ra), pi / 2, "AbsTol", 1e-12);
        end

        %% ---- 日陰判定 ----
        function test_eclipse_judge(test_case)
            sun = [1; 0; 0];
            r_orbit = test_case.RE + 550 * test_case.KM;
            % 太陽の真反対：日陰
            test_case.verifyTrue(is_in_eclipse([-r_orbit; 0; 0], sun, test_case.RE));
            % 太陽側：日照
            test_case.verifyFalse(is_in_eclipse([r_orbit; 0; 0], sun, test_case.RE));
            % 夜側だが、影の円柱の外（軸から Re 以上離れている）：日照
            test_case.verifyFalse(is_in_eclipse([-1e6; r_orbit; 0], sun, test_case.RE));
        end

        %% ---- 地上局の可視判定 ----
        function test_elevation_zenith(test_case)
            % 地上局の真上 550 km にいる衛星：仰角 90°、距離 550 km
            lat = deg2rad(35.7); lon = deg2rad(139.7);
            alt = 550 * test_case.KM;
            r_sat = (test_case.RE + alt) * [cos(lat) * cos(lon); cos(lat) * sin(lon); sin(lat)];
            [el, ~, slant] = calc_elevation(r_sat, lat, lon, 0, test_case.RE);
            test_case.verifyEqual(el, pi / 2, "AbsTol", 1e-6);
            test_case.verifyEqual(slant, alt, "RelTol", 1e-9);
        end

        function test_elevation_other_side(test_case)
            % 地球の反対側にいる衛星は地平線の下（仰角が負）
            lat = deg2rad(35.7); lon = deg2rad(139.7);
            r_sat = -(test_case.RE + 550 * test_case.KM) * [cos(lat) * cos(lon); cos(lat) * sin(lon); sin(lat)];
            el = calc_elevation(r_sat, lat, lon, 0, test_case.RE);
            test_case.verifyLessThan(el, 0);
        end

        function test_azimuth_north(test_case)
            % 地上局より少し北（同じ経度）の上空にいる衛星は、方位角 0°（北）に見える
            lat = deg2rad(35.7); lon = deg2rad(139.7);
            sat_lat = lat + deg2rad(5);
            r_sat = (test_case.RE + 550 * test_case.KM) * ...
                [cos(sat_lat) * cos(lon); cos(sat_lat) * sin(lon); sin(sat_lat)];
            [~, az, ~] = calc_elevation(r_sat, lat, lon, 0, test_case.RE);
            test_case.verifyEqual(az, 0, "AbsTol", 1e-9);
        end

        %% ---- 姿勢 ----
        function test_nadir_attitude_axes(test_case)
            % x 軸上を +y 方向に進む円軌道：機体の +z が地球中心（−x）、+x が進行方向（+y）を向く
            r = [7000e3; 0; 0];  v = [0; 7.5e3; 0];
            [q, omega] = nadir_attitude(r, v);
            dcm = quat_to_dcm_local(q);
            test_case.verifyEqual(dcm * [-1; 0; 0], [0; 0; 1], "AbsTol", 1e-12, "+z が地球の中心を向いていません");
            test_case.verifyEqual(dcm * [0; 1; 0], [1; 0; 0], "AbsTol", 1e-12, "+x が進行方向を向いていません");
            test_case.verifyEqual(omega, [0; -norm(v) / norm(r); 0], "RelTol", 1e-12);
        end

        function test_dcm_to_quat_matches_aerospace(test_case)
            % Aerospace Toolbox がある環境では、dcm2quat と同じ結果になるか比べる
            test_case.assumeTrue(license("test", "Aerospace_Toolbox") && exist("dcm2quat", "file") > 0, ...
                "Aerospace Toolbox がないので、このテストは飛ばします");
            rng(1);
            for k = 1:20
                [u, ~, w] = svd(randn(3));
                dcm = u * w';
                if det(dcm) < 0, dcm(:, 3) = -dcm(:, 3); end   % 回転行列（行列式 +1）にする
                q_ref = dcm2quat(dcm)';
                if q_ref(1) < 0, q_ref = -q_ref; end
                test_case.verifyEqual(dcm_to_quat(dcm), q_ref, "AbsTol", 1e-12);
            end
        end

        %% ---- 区間の検出・昇交点赤経 ----
        function test_find_intervals_interpolation(test_case)
            % 値がしきい値 1 をまたぐ時刻を、前後2点の直線補間で求められるか
            time_s = (0:10:60)';
            value = [0; 0.5; 2; 2; 2; 0.5; 0];
            intervals = find_intervals(time_s, value, 1);
            % 10〜20 s の間で 0.5→2 なので、1 になるのは 10 + 10 × (0.5/1.5) = 13.33 s
            test_case.verifyEqual(intervals, [10 + 10/3, 50 - 10/3], "AbsTol", 1e-9);
        end

        function test_find_intervals_edges(test_case)
            % 最初から区間の中・最後まで区間の中のときは、計算の端の時刻で区切る
            intervals = find_intervals((0:4)', [1; 1; 0; 1; 1], 0.5);
            test_case.verifyEqual(intervals, [0, 1.5; 2.5, 4], "AbsTol", 1e-12);
        end

        function test_raan_from_state(test_case)
            sma = test_case.RE + 550 * test_case.KM;
            raan_in = deg2rad([10, 200]);
            for k = 1:numel(raan_in)
                [r, v] = kepler_to_eci(sma, 0, deg2rad(97.6), raan_in(k), 0, deg2rad(33), test_case.MU);
                test_case.verifyEqual(raan_from_state(r', v'), raan_in(k), "AbsTol", 1e-12);
            end
        end

        %% ---- 3D 表示への変換 ----
        function test_sim3d_fields(test_case)
            % 衛星の向き：物体の x 軸（ヨー・ピッチで決まる前向き）が地球の中心を向く
            params = init_params();
            r_eci = [3e6; 4e6; 5e6];  sun = [1; 0; 0];
            [earth_rot, ~, gs_color, sun_rot, sun_pos, sat_pos, sat_rot, sat_color] = ...
                sim3d_fields_from_state(r_eci, sun, 0.5, 1, 0, params);
            % ECI → 3D 表示は y を反転し、1e6 m = 1 で割る
            test_case.verifyEqual(sat_pos, [3, -4, 5], "AbsTol", 1e-12);
            pitch = sat_rot(2); yaw = sat_rot(3);
            forward = [cos(pitch) * cos(yaw), cos(pitch) * sin(yaw), sin(pitch)];
            test_case.verifyEqual(forward, -sat_pos / norm(sat_pos), "AbsTol", 1e-12);
            % 太陽の光は太陽から地球へ（太陽の印と逆向き）
            pitch = sun_rot(2); yaw = sun_rot(3);
            light_dir = [cos(pitch) * cos(yaw), cos(pitch) * sin(yaw), sin(pitch)];
            test_case.verifyEqual(light_dir, -sun_pos / norm(sun_pos), "AbsTol", 1e-12);
            % 地球の回転：左手系なので −gmst（＋画像の向きの補正 π）
            test_case.verifyEqual(earth_rot, [0, 0, pi - 0.5], "AbsTol", 1e-12);
            % 色：日照なら金色、地上局から見えないならオレンジ
            test_case.verifyEqual(sat_color, [0.95 0.78 0.30], "AbsTol", 1e-12);
            test_case.verifyEqual(gs_color, [0.96 0.45 0.19], "AbsTol", 1e-12);
        end

        %% ---- 設定値 ----
        function test_init_params_default(test_case)
            params = init_params();
            test_case.verifyEqual(params.orbit.sma_m, 6928137, "AbsTol", 1e-6);
            test_case.verifyEqual(rad2deg(params.orbit.inc_rad), 97.59, "AbsTol", 0.01);
            test_case.verifyEqual(norm(params.orbit.r0_eci), params.orbit.sma_m, "RelTol", 1e-12);
            % 慣性モーメント（設計書 4.1節：Ixx = Iyy ≈ 0.042、Izz ≈ 0.0067）
            inertia = diag(params.sat.inertia_kgm2);
            test_case.verifyEqual(inertia', [0.042, 0.042, 0.0067], "AbsTol", 0.0005);
        end
    end
end

% ---- 補助関数（テストの中だけで使う）----
function dcm = quat_to_dcm_local(q)
% クォータニオン [q0; q1; q2; q3]（スカラー部が先頭）から回転行列（ECI→機体）を作る
q0 = q(1); q1 = q(2); q2 = q(3); q3 = q(4);
dcm = [q0^2 + q1^2 - q2^2 - q3^2, 2 * (q1 * q2 + q0 * q3),   2 * (q1 * q3 - q0 * q2); ...
       2 * (q1 * q2 - q0 * q3),   q0^2 - q1^2 + q2^2 - q3^2, 2 * (q2 * q3 + q0 * q1); ...
       2 * (q1 * q3 + q0 * q2),   2 * (q2 * q3 - q0 * q1),   q0^2 - q1^2 - q2^2 + q3^2];
end
