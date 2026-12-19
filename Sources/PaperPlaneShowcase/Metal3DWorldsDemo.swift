import PaperPlane
import Foundation

enum Metal3DWorldsDemo {
    static func build(compact: Bool) -> ShowcaseDemo {
        let viewW = compact ? 316 : 480
        let viewH = compact ? 256 : 330

        let source = """
        import SwiftUI
        import Capabilities

        private let gargantuaMSL = \"\"\"
        float2 p = float2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
        p.x *= size.x / max(size.y, 1.0);

        float t = time * (0.4 + p0 * 1.15);
        float yaw = (touchUV.x - 0.5) * 6.28318 + p5 * t * 0.18;
        float pitch = clamp((0.5 - touchUV.y) * 1.35 + 0.14, -1.05, 1.05);
        float camDist = mix(16.2, 9.2, p3);

        float3 ro = float3(
            cos(pitch) * sin(yaw) * camDist,
            sin(pitch) * camDist,
            cos(pitch) * cos(yaw) * camDist
        );
        float3 forward = normalize(-ro);
        float3 right = normalize(cross(forward, float3(0.0, 1.0, 0.0)));
        float3 up = cross(right, forward);
        float3 rd = normalize(forward * 1.95 + right * p.x + up * p.y);

        float jitter = fract(sin(dot(fragCoord, float2(12.9898, 78.233))) * 43758.5453);
        float3 pos = ro + rd * (jitter * 0.12);
        float3 dir = rd;
        float3 angMom = cross(ro, rd);
        float h2 = dot(angMom, angMom);

        float grav = 1.0 + p2 * 0.68;
        float diskGain = 0.85 + p1 * 1.65;
        float hueShift = p4 * 6.28318;
        float paletteMix = 0.5 - 0.5 * cos(hueShift);

        float3 accum = float3(0.0);
        float trans = 1.0;
        float absorbed = 0.0;
        float minR = 100.0;

        for (int i = 0; i < 112; i++) {
            float r2 = dot(pos, pos);
            float r = sqrt(max(r2, 1e-5));
            minR = min(minR, r);
            if (r < 1.0) {
                absorbed = 1.0;
                break;
            }

            float stepSize = clamp(r * 0.068, 0.04, 0.34);
            float3 acc = -1.5 * grav * h2 * pos / (r2 * r2 * r + 0.002);
            dir = normalize(dir + acc * stepSize);
            float3 nextPos = pos + dir * stepSize;

            float crossed = (pos.y * nextPos.y <= 0.0) ? 1.0 : 0.0;
            float diskH = 0.045 + max(r - 1.75, 0.0) * 0.022;

            if (crossed > 0.5 || abs(pos.y) < diskH * 2.5) {
                float3 sampleP = pos;
                float weight = exp(-pow(pos.y / diskH, 2.0)) * stepSize * 1.35;
                if (crossed > 0.5) {
                    float frac = clamp(abs(pos.y) / max(abs(pos.y - nextPos.y), 1e-5), 0.0, 1.0);
                    sampleP = mix(pos, nextPos, frac);
                    weight = max(weight, 0.42);
                }
                float sr = length(sampleP.xz);
                if (sr > 1.62 && sr < 5.65) {
                    float innerEdge = smoothstep(1.62, 2.02, sr);
                    float outerEdge = 1.0 - smoothstep(2.9, 5.65, sr);
                    float radProfile = innerEdge * outerEdge;

                    float ang = atan2(sampleP.z, sampleP.x);
                    float kepler = t * 1.65 / pow(max(sr, 1.2), 1.2);
                    float spiral = ang + kepler - 3.6 * log(max(sr, 1.0));

                    float s1 = sin(spiral * 2.0 + sr * 1.8) * 0.5 + 0.5;
                    float s2 = sin(spiral * 5.0 - sr * 4.4 + t * 0.6) * 0.5 + 0.5;
                    float s3 = cos(spiral * 11.0 + sr * 8.5 - t * 1.1) * 0.5 + 0.5;
                    float lanes = 0.38 + 0.62 * pow(0.5 + 0.5 * sin(sr * 13.5 - t * 0.7 + s1 * 2.4), 1.3);
                    float turb = mix(0.24, 1.0, s1 * 0.48 + s2 * 0.34 + s3 * 0.18) * lanes;

                    float3 vel = normalize(float3(-sampleP.z, 0.0, sampleP.x) + float3(1e-5, 0.0, 0.0));
                    float doppler = dot(vel, -dir);
                    float beaming = pow(clamp(1.0 + doppler * 0.55, 0.32, 1.95), 2.3);

                    float temp = clamp((1.0 - (sr - 1.62) / 3.9) * 0.88 + doppler * 0.25 + s2 * 0.15, 0.0, 1.0);
                    float3 warm = mix(float3(0.58, 0.09, 0.02), float3(1.0, 0.46, 0.10), smoothstep(0.0, 0.52, temp));
                    warm = mix(warm, float3(1.0, 0.94, 0.84), smoothstep(0.48, 1.0, temp));
                    float3 cool = mix(float3(0.14, 0.05, 0.42), float3(0.18, 0.68, 1.0), smoothstep(0.0, 0.52, temp));
                    cool = mix(cool, float3(0.94, 0.98, 1.0), smoothstep(0.48, 1.0, temp));
                    float3 diskCol = mix(warm, cool, paletteMix);

                    float alpha = clamp(radProfile * turb * weight * 1.55, 0.0, 0.92);
                    accum += trans * diskCol * alpha * beaming * diskGain * 2.2;
                    trans *= (1.0 - alpha * 0.72);
                }
            }

            pos = nextPos;
            if (r > 22.0 || trans < 0.01) {
                break;
            }
        }

        float einstein = exp(-pow((minR - 1.44) * 9.5, 2.0)) * (1.0 - absorbed * 0.65);
        float3 ringTint = mix(float3(1.0, 0.84, 0.58), float3(0.58, 0.88, 1.0), paletteMix);
        accum += ringTint * einstein * (1.1 + p1 * 0.9) * (0.35 + trans * 0.65);

        if (absorbed < 0.5) {
            float3 bd = normalize(dir);
            float mw = exp(-pow(abs(bd.y * 2.1 + bd.x * 0.42), 1.5) * 4.2);
            float n1 = sin(bd.x * 6.0 + bd.z * 4.5) * cos(bd.y * 7.0 - bd.x * 3.5);
            float n2 = sin(bd.z * 11.0 - bd.y * 8.0) * 0.5 + 0.5;
            float3 neb = float3(0.008, 0.011, 0.025) + float3(0.055, 0.028, 0.11) * mw * (0.5 + 0.5 * n1);
            neb += float3(0.025, 0.06, 0.13) * mw * n2 * 0.45;

            float3 cellA = floor(bd * 130.0);
            float3 fracA = fract(bd * 130.0) - 0.5;
            float rndA = fract(sin(dot(cellA, float3(127.1, 311.7, 74.7))) * 43758.5453);
            float starA = smoothstep(0.16, 0.01, length(fracA)) * step(0.962, rndA);
            float3 starColA = mix(float3(1.0, 0.84, 0.66), float3(0.74, 0.88, 1.0), fract(rndA * 29.3));

            float3 cellB = floor(bd * 230.0);
            float3 fracB = fract(bd * 230.0) - 0.5;
            float rndB = fract(sin(dot(cellB, float3(269.5, 183.3, 419.2))) * 29431.231);
            float starB = smoothstep(0.14, 0.01, length(fracB)) * step(0.978, rndB);

            accum += trans * (neb + starColA * starA * 2.4 + float3(0.85, 0.92, 1.0) * starB * 1.35);
        }

        float3 col = (accum * (2.51 * accum + 0.03)) / (accum * (2.43 * accum + 0.59) + 0.14);
        col = pow(clamp(col, 0.0, 1.0), float3(1.0 / 2.2));
        float vig = 1.0 - dot(p * 0.28, p * 0.28);
        col *= clamp(vig, 0.72, 1.0);
        return float4(col, 1.0);
        \"\"\"

        private let mandelbulbMSL = \"\"\"
        float2 p = float2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
        p.x *= size.x / max(size.y, 1.0);

        float t = time * (0.28 + p0 * 0.65);
        float yaw = (touchUV.x - 0.5) * 6.28318 + p5 * t * 0.35;
        float pitch = clamp((0.5 - touchUV.y) * 1.4 + 0.22, -1.25, 1.25);
        float camDist = mix(3.35, 1.98, p3);

        float3 ro = float3(
            cos(pitch) * sin(yaw) * camDist,
            sin(pitch) * camDist,
            cos(pitch) * cos(yaw) * camDist
        );
        float3 forward = normalize(-ro);
        float3 right = normalize(cross(forward, float3(0.0, 1.0, 0.0)));
        float3 up = cross(right, forward);
        float3 rd = normalize(forward * 1.8 + right * p.x + up * p.y);

        float power = 6.0 + p1 * 4.0 + sin(t * 0.4) * 0.25;
        float glowGain = 0.55 + p2 * 1.35;
        float hueShift = p4 * 6.28318;

        float dist = 0.0;
        float hit = 0.0;
        float steps = 0.0;
        float minTrap = 10.0;
        float axisTrap = 10.0;
        float corona = 0.0;
        float3 hitPos = ro;

        for (int i = 0; i < 42; i++) {
            float3 pos = ro + rd * dist;
            float pr = length(pos);
            float d = 0.0;
            if (pr > 1.72) {
                d = pr - 1.48;
            } else {
                float3 z = pos;
                float dr = 1.0;
                float r = 0.0;
                float localMin = 10.0;
                float localAxis = 10.0;
                for (int j = 0; j < 6; j++) {
                    r = length(z);
                    if (r > 2.2) {
                        break;
                    }
                    localMin = min(localMin, r);
                    localAxis = min(localAxis, abs(z.y) + abs(z.x) * 0.35);
                    float theta = acos(clamp(z.z / max(r, 1e-5), -1.0, 1.0));
                    float phi = atan2(z.y, z.x);
                    dr = pow(max(r, 1e-5), power - 1.0) * power * dr + 1.0;
                    float zr = pow(max(r, 1e-5), power);
                    theta = theta * power;
                    phi = phi * power;
                    z = zr * float3(sin(theta) * cos(phi), sin(phi) * sin(theta), cos(theta)) + pos;
                }
                d = 0.5 * log(max(r, 1e-5)) * r / max(dr, 1e-4);
                minTrap = localMin;
                axisTrap = localAxis;
            }

            corona += exp(-max(d, 0.0) * 16.0) * 0.022;
            if (d < 0.0015 * (1.0 + dist * 0.25)) {
                hit = 1.0;
                hitPos = pos;
                break;
            }
            dist += max(d * 0.78, 0.002);
            steps += 1.0;
            if (dist > 6.5) {
                break;
            }
        }

        float3 dpx = dfdx(hitPos);
        float3 dpy = dfdy(hitPos);
        float3 n = normalize(cross(dpx, dpy) + float3(1e-6, 1e-6, 1e-6));
        if (dot(n, rd) > 0.0) {
            n = -n;
        }
        float3 radN = normalize(hitPos + float3(1e-5));
        n = normalize(mix(n, radN, 0.26));

        float bgGrad = clamp(1.0 - length(p * 0.65), 0.0, 1.0);
        float3 bg = mix(float3(0.008, 0.010, 0.026), float3(0.032, 0.018, 0.072), bgGrad);
        float3 haloTint = 0.5 + 0.5 * cos(hueShift + float3(0.1, 2.2, 4.3));
        float3 rimTint = 0.5 + 0.5 * cos(hueShift + 2.4 + float3(0.1, 2.2, 4.3));
        float3 col = bg + haloTint * corona * glowGain * 0.55;

        if (hit > 0.5) {
            float ao = pow(clamp(1.0 - steps / 42.0, 0.02, 1.0), 2.1);
            float3 keyDir = normalize(float3(0.7, 0.85, 0.55));
            float3 fillDir = normalize(float3(-0.75, -0.2, 0.55));
            float3 rimDir = normalize(float3(-0.1, 0.65, -0.95));

            float diffKey = max(dot(n, keyDir), 0.0);
            float diffFill = max(dot(n, fillDir), 0.0);
            float spec = pow(max(dot(reflect(-keyDir, n), -rd), 0.0), 48.0);
            float fresnel = pow(1.0 - max(dot(n, -rd), 0.0), 3.2);

            float trapNorm = clamp(minTrap * 1.15, 0.0, 1.0);
            float3 deepBase = mix(float3(0.06, 0.14, 0.34), float3(0.28, 0.07, 0.28), 0.5 + 0.5 * sin(hueShift));
            float3 jewel = 0.5 + 0.5 * cos(trapNorm * 4.8 + axisTrap * 2.4 + hueShift + float3(0.0, 1.9, 3.8));
            float3 gold = float3(1.0, 0.76, 0.34);
            float3 albedo = mix(deepBase, jewel, smoothstep(0.18, 0.78, trapNorm));
            albedo = mix(albedo, gold, smoothstep(0.62, 1.0, trapNorm) * 0.72);

            float3 lit = albedo * (0.06 + 1.15 * diffKey) * ao;
            lit += rimTint * diffFill * 0.42 * ao;
            lit += float3(1.0, 0.94, 0.86) * spec * (0.55 + ao * 0.9);
            lit += haloTint * fresnel * (0.75 + glowGain * 0.65);
            lit += rimTint * max(dot(n, rimDir), 0.0) * 0.45;
            lit += haloTint * corona * glowGain * 0.18;
            col = lit;
        }

        col = (col * (2.51 * col + 0.03)) / (col * (2.43 * col + 0.59) + 0.14);
        col = pow(clamp(col, 0.0, 1.0), float3(1.0 / 2.2));
        return float4(col, 1.0);
        \"\"\"

        private let archipelagoMSL = \"\"\"
        float2 p = float2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
        p.x *= size.x / max(size.y, 1.0);

        float t = time * (0.45 + p0 * 1.15);
        float yaw = (touchUV.x - 0.5) * 6.28318 + p5 * t * 0.14 + 0.55;
        float pitch = clamp((0.5 - touchUV.y) * 0.65 + 0.14, 0.03, 0.75);
        float camDist = mix(12.2, 6.8, p3);

        float3 ro = float3(
            cos(pitch) * sin(yaw) * camDist,
            max(sin(pitch) * camDist + 0.35, 0.65),
            cos(pitch) * cos(yaw) * camDist
        );
        float3 target = float3(0.0, 1.05, 0.0);
        float3 forward = normalize(target - ro);
        float3 right = normalize(cross(forward, float3(0.0, 1.0, 0.0)));
        float3 up = cross(right, forward);
        float3 rd = normalize(forward * 1.75 + right * p.x + up * p.y);

        float peakScale = 1.65 + p1 * 1.85;
        float sunElev = mix(0.05, 0.52, p2);
        float3 sunDir = normalize(float3(-0.48, sunElev, -0.87));
        float warmShift = p4;

        float3 skyZenith = mix(float3(0.03, 0.07, 0.22), float3(0.07, 0.24, 0.58), smoothstep(0.05, 0.42, sunElev));
        float3 skyMid = mix(float3(0.32, 0.14, 0.34), float3(0.32, 0.52, 0.78), smoothstep(0.05, 0.45, sunElev));
        float3 skyHorizon = mix(float3(1.0, 0.34, 0.11), float3(0.96, 0.76, 0.58), smoothstep(0.06, 0.48, sunElev));
        skyHorizon = mix(skyHorizon, float3(0.82, 0.22, 0.58), warmShift * 0.55);
        float3 sunCol = mix(float3(1.0, 0.46, 0.14), float3(1.0, 0.94, 0.78), smoothstep(0.05, 0.38, sunElev));

        float sunAmt = max(dot(rd, sunDir), 0.0);
        float skyH = clamp(max(rd.y, 0.0), 0.0, 1.0);
        float3 sky = mix(skyHorizon, skyMid, smoothstep(0.0, 0.24, skyH));
        sky = mix(sky, skyZenith, smoothstep(0.18, 0.72, skyH));
        sky += sunCol * pow(sunAmt, 8.0) * 0.55;
        sky += float3(1.0, 0.96, 0.88) * pow(sunAmt, 220.0) * 3.0;

        if (rd.y > 0.015) {
            float2 cldUV = ro.xz + rd.xz * ((9.5 - ro.y) / max(rd.y, 0.025));
            float2 cP = cldUV * 0.075 + float2(t * 0.05, -t * 0.025);
            float2 cR = float2(cP.x * 0.8 - cP.y * 0.6, cP.x * 0.6 + cP.y * 0.8);
            float c1 = sin(cP.x * 1.4 + cos(cP.y * 1.2)) * cos(cP.y * 1.3 - sin(cP.x * 0.9));
            float c2 = sin(cR.x * 3.1 - cR.y * 2.4 + t * 0.08) * 0.5;
            float c3 = cos(cR.x * 6.2 + cR.y * 5.3) * 0.22;
            float cloud = smoothstep(0.14, 0.82, c1 * 0.55 + c2 * 0.35 + c3 + 0.16) * smoothstep(0.015, 0.22, rd.y);
            float3 cloudCol = mix(skyMid * 0.85, sunCol * 1.35, 0.32 + 0.68 * pow(sunAmt, 2.5));
            sky = mix(sky, cloudCol, cloud * 0.62);
        }

        float dist = 0.0;
        float hitKind = 0.0;
        float3 hitPos = ro;

        for (int i = 0; i < 120; i++) {
            float3 pos = ro + rd * dist;
            if (pos.y <= 0.0) {
                float tWater = (0.0 - ro.y) / min(rd.y, -1e-4);
                hitPos = ro + rd * max(tWater, 0.0);
                dist = max(tWater, 0.0);
                hitKind = 2.0;
                break;
            }
            float2 q = pos.xz;
            float2 w = q + 0.65 * float2(sin(q.y * 0.42 + 0.7), cos(q.x * 0.38 - 0.5));
            float2 q1 = float2(w.x * 0.8 - w.y * 0.6, w.x * 0.6 + w.y * 0.8);
            float2 q2 = float2(q1.x * 0.8 - q1.y * 0.6, q1.x * 0.6 + q1.y * 0.8);
            float2 q3 = float2(q2.x * 0.8 - q2.y * 0.6, q2.x * 0.6 + q2.y * 0.8);

            float islandA = exp(-dot(q - float2(-0.6, -0.4), q - float2(-0.6, -0.4)) * 0.095);
            float islandB = 0.75 * exp(-dot(q - float2(2.6, 1.3), q - float2(2.6, 1.3)) * 0.14);
            float islandC = 0.55 * exp(-dot(q - float2(-3.1, 2.1), q - float2(-3.1, 2.1)) * 0.18);
            float env = islandA + islandB + islandC;

            float n1 = 1.0 - abs(sin(w.x * 0.62) * cos(w.y * 0.58));
            float n2 = 1.0 - abs(sin(q1.x * 1.28 + 1.1) * cos(q1.y * 1.18 - 0.8));
            float n3 = 1.0 - abs(sin(q2.x * 2.55 - 0.6) * cos(q2.y * 2.35 + 1.4));
            float n4 = 0.5 + 0.5 * sin(q3.x * 5.2 + q3.y * 4.7);
            float h = (n1 * n1 * 1.18 + n2 * n2 * 0.52 + n3 * 0.24 + n4 * 0.09) * peakScale * env - 0.26;

            float d = pos.y - h;
            if (d < 0.008 * (1.0 + dist * 0.08)) {
                hitPos = pos;
                hitKind = 1.0;
                break;
            }
            dist += max(d * 0.22, 0.025);
            if (dist > 30.0) {
                break;
            }
        }

        float3 col = sky;

        if (hitKind > 0.5 && hitKind < 1.5) {
            float eps = 0.035;
            float2 qx1 = hitPos.xz + float2(eps, 0.0);
            float2 wx1 = qx1 + 0.65 * float2(sin(qx1.y * 0.42 + 0.7), cos(qx1.x * 0.38 - 0.5));
            float2 qx1r = float2(wx1.x * 0.8 - wx1.y * 0.6, wx1.x * 0.6 + wx1.y * 0.8);
            float2 qx1r2 = float2(qx1r.x * 0.8 - qx1r.y * 0.6, qx1r.x * 0.6 + qx1r.y * 0.8);
            float ex1 = exp(-dot(qx1 - float2(-0.6, -0.4), qx1 - float2(-0.6, -0.4)) * 0.095) + 0.75 * exp(-dot(qx1 - float2(2.6, 1.3), qx1 - float2(2.6, 1.3)) * 0.14) + 0.55 * exp(-dot(qx1 - float2(-3.1, 2.1), qx1 - float2(-3.1, 2.1)) * 0.18);
            float hx1 = (pow(1.0 - abs(sin(wx1.x * 0.62) * cos(wx1.y * 0.58)), 2.0) * 1.18 + pow(1.0 - abs(sin(qx1r.x * 1.28 + 1.1) * cos(qx1r.y * 1.18 - 0.8)), 2.0) * 0.52 + (1.0 - abs(sin(qx1r2.x * 2.55 - 0.6) * cos(qx1r2.y * 2.35 + 1.4))) * 0.24) * peakScale * ex1 - 0.26;

            float2 qx0 = hitPos.xz - float2(eps, 0.0);
            float2 wx0 = qx0 + 0.65 * float2(sin(qx0.y * 0.42 + 0.7), cos(qx0.x * 0.38 - 0.5));
            float2 qx0r = float2(wx0.x * 0.8 - wx0.y * 0.6, wx0.x * 0.6 + wx0.y * 0.8);
            float2 qx0r2 = float2(qx0r.x * 0.8 - qx0r.y * 0.6, qx0r.x * 0.6 + qx0r.y * 0.8);
            float ex0 = exp(-dot(qx0 - float2(-0.6, -0.4), qx0 - float2(-0.6, -0.4)) * 0.095) + 0.75 * exp(-dot(qx0 - float2(2.6, 1.3), qx0 - float2(2.6, 1.3)) * 0.14) + 0.55 * exp(-dot(qx0 - float2(-3.1, 2.1), qx0 - float2(-3.1, 2.1)) * 0.18);
            float hx0 = (pow(1.0 - abs(sin(wx0.x * 0.62) * cos(wx0.y * 0.58)), 2.0) * 1.18 + pow(1.0 - abs(sin(qx0r.x * 1.28 + 1.1) * cos(qx0r.y * 1.18 - 0.8)), 2.0) * 0.52 + (1.0 - abs(sin(qx0r2.x * 2.55 - 0.6) * cos(qx0r2.y * 2.35 + 1.4))) * 0.24) * peakScale * ex0 - 0.26;

            float2 qz1 = hitPos.xz + float2(0.0, eps);
            float2 wz1 = qz1 + 0.65 * float2(sin(qz1.y * 0.42 + 0.7), cos(qz1.x * 0.38 - 0.5));
            float2 qz1r = float2(wz1.x * 0.8 - wz1.y * 0.6, wz1.x * 0.6 + wz1.y * 0.8);
            float2 qz1r2 = float2(qz1r.x * 0.8 - qz1r.y * 0.6, qz1r.x * 0.6 + qz1r.y * 0.8);
            float ez1 = exp(-dot(qz1 - float2(-0.6, -0.4), qz1 - float2(-0.6, -0.4)) * 0.095) + 0.75 * exp(-dot(qz1 - float2(2.6, 1.3), qz1 - float2(2.6, 1.3)) * 0.14) + 0.55 * exp(-dot(qz1 - float2(-3.1, 2.1), qz1 - float2(-3.1, 2.1)) * 0.18);
            float hz1 = (pow(1.0 - abs(sin(wz1.x * 0.62) * cos(wz1.y * 0.58)), 2.0) * 1.18 + pow(1.0 - abs(sin(qz1r.x * 1.28 + 1.1) * cos(qz1r.y * 1.18 - 0.8)), 2.0) * 0.52 + (1.0 - abs(sin(qz1r2.x * 2.55 - 0.6) * cos(qz1r2.y * 2.35 + 1.4))) * 0.24) * peakScale * ez1 - 0.26;

            float2 qz0 = hitPos.xz - float2(0.0, eps);
            float2 wz0 = qz0 + 0.65 * float2(sin(qz0.y * 0.42 + 0.7), cos(qz0.x * 0.38 - 0.5));
            float2 qz0r = float2(wz0.x * 0.8 - wz0.y * 0.6, wz0.x * 0.6 + wz0.y * 0.8);
            float2 qz0r2 = float2(qz0r.x * 0.8 - qz0r.y * 0.6, qz0r.x * 0.6 + qz0r.y * 0.8);
            float ez0 = exp(-dot(qz0 - float2(-0.6, -0.4), qz0 - float2(-0.6, -0.4)) * 0.095) + 0.75 * exp(-dot(qz0 - float2(2.6, 1.3), qz0 - float2(2.6, 1.3)) * 0.14) + 0.55 * exp(-dot(qz0 - float2(-3.1, 2.1), qz0 - float2(-3.1, 2.1)) * 0.18);
            float hz0 = (pow(1.0 - abs(sin(wz0.x * 0.62) * cos(wz0.y * 0.58)), 2.0) * 1.18 + pow(1.0 - abs(sin(qz0r.x * 1.28 + 1.1) * cos(qz0r.y * 1.18 - 0.8)), 2.0) * 0.52 + (1.0 - abs(sin(qz0r2.x * 2.55 - 0.6) * cos(qz0r2.y * 2.35 + 1.4))) * 0.24) * peakScale * ez0 - 0.26;

            float3 terrainN = normalize(float3(hx0 - hx1, 2.0 * eps, hz0 - hz1));
            float sh = 1.0;
            float st = 0.14;
            for (int s = 0; s < 24; s++) {
                float3 sp = hitPos + sunDir * st;
                float2 sq = sp.xz;
                float2 sw = sq + 0.65 * float2(sin(sq.y * 0.42 + 0.7), cos(sq.x * 0.38 - 0.5));
                float2 sq1 = float2(sw.x * 0.8 - sw.y * 0.6, sw.x * 0.6 + sw.y * 0.8);
                float senv = exp(-dot(sq - float2(-0.6, -0.4), sq - float2(-0.6, -0.4)) * 0.095)
                           + 0.75 * exp(-dot(sq - float2(2.6, 1.3), sq - float2(2.6, 1.3)) * 0.14)
                           + 0.55 * exp(-dot(sq - float2(-3.1, 2.1), sq - float2(-3.1, 2.1)) * 0.18);
                float sn1 = 1.0 - abs(sin(sw.x * 0.62) * cos(sw.y * 0.58));
                float sn2 = 1.0 - abs(sin(sq1.x * 1.28 + 1.1) * cos(sq1.y * 1.18 - 0.8));
                float shH = (sn1 * sn1 * 1.18 + sn2 * sn2 * 0.52) * peakScale * senv - 0.26;
                float sd = sp.y - shH;
                sh = min(sh, clamp(7.0 * sd / st, 0.0, 1.0));
                st += max(sd * 0.55, 0.15);
                if (sh < 0.05 || st > 10.0) {
                    break;
                }
            }

            float3 basalt = float3(0.08, 0.085, 0.11);
            float3 pine = float3(0.06, 0.20, 0.12);
            float3 snow = float3(0.96, 0.97, 1.0);
            float slope = clamp(terrainN.y, 0.0, 1.0);
            float3 albedo = mix(basalt, pine, smoothstep(0.55, 0.82, slope) * (1.0 - smoothstep(0.65, 1.45, hitPos.y)));
            float snowMask = smoothstep(0.95, 1.85, hitPos.y + slope * 0.65);
            albedo = mix(albedo, snow, snowMask);

            float diff = max(dot(terrainN, sunDir), 0.0) * sh;
            float skyFill = 0.5 + 0.5 * terrainN.y;
            float3 surf = albedo * (sunCol * diff * 2.1 + skyZenith * skyFill * 0.65 + skyHorizon * 0.14);
            float fog = 1.0 - exp(-dist * dist * 0.0022);
            col = mix(surf, mix(skyHorizon, skyMid, 0.35), clamp(fog, 0.0, 1.0));
        } else if (hitKind > 1.5) {
            float2 wq = hitPos.xz;
            float wx = cos(wq.x * 2.4 + t * 1.8 + sin(wq.y * 1.6)) * 0.042
                     + cos(wq.x * 5.6 - wq.y * 4.2 - t * 2.7) * 0.024
                     + sin(wq.x * 11.4 + wq.y * 8.2 + t * 3.5) * 0.012;
            float wz = sin(wq.y * 2.7 - t * 1.6 + cos(wq.x * 1.7)) * 0.042
                     + sin(wq.x * 4.8 + wq.y * 5.9 + t * 2.3) * 0.024
                     + cos(wq.x * 9.2 - wq.y * 10.6 - t * 3.2) * 0.012;
            float3 wn = normalize(float3(wx, 1.0, wz));
            float3 rDir = reflect(rd, wn);
            rDir.y = max(rDir.y, 0.01);

            float rSun = max(dot(rDir, sunDir), 0.0);
            float3 reflCol = mix(skyHorizon, skyMid, smoothstep(0.0, 0.28, rDir.y));
            reflCol = mix(reflCol, skyZenith, smoothstep(0.24, 0.75, rDir.y));
            reflCol += sunCol * pow(rSun, 10.0) * 0.72;

            float rt = 0.18;
            for (int r = 0; r < 32; r++) {
                float3 rp = hitPos + rDir * rt;
                float2 rq = rp.xz;
                float2 rw = rq + 0.65 * float2(sin(rq.y * 0.42 + 0.7), cos(rq.x * 0.38 - 0.5));
                float2 rq1 = float2(rw.x * 0.8 - rw.y * 0.6, rw.x * 0.6 + rw.y * 0.8);
                float renv = exp(-dot(rq - float2(-0.6, -0.4), rq - float2(-0.6, -0.4)) * 0.095)
                           + 0.75 * exp(-dot(rq - float2(2.6, 1.3), rq - float2(2.6, 1.3)) * 0.14)
                           + 0.55 * exp(-dot(rq - float2(-3.1, 2.1), rq - float2(-3.1, 2.1)) * 0.18);
                float rn1 = 1.0 - abs(sin(rw.x * 0.62) * cos(rw.y * 0.58));
                float rn2 = 1.0 - abs(sin(rq1.x * 1.28 + 1.1) * cos(rq1.y * 1.18 - 0.8));
                float rh = (rn1 * rn1 * 1.18 + rn2 * rn2 * 0.52) * peakScale * renv - 0.26;
                float rdif = rp.y - rh;
                if (rdif < 0.04) {
                    float snowM = smoothstep(1.2, 2.0, rp.y);
                    float3 mCol = mix(float3(0.05, 0.07, 0.11), float3(0.88, 0.85, 0.92), snowM);
                    mCol *= (0.35 + 0.65 * smoothstep(0.0, 2.0, rp.y)) * mix(skyHorizon, sunCol, 0.55);
                    reflCol = mix(mCol, skyHorizon, clamp(rt / 18.0, 0.0, 0.85));
                    break;
                }
                rt += max(rdif * 0.6, 0.16);
                if (rt > 16.0) {
                    break;
                }
            }

            float fresnel = 0.04 + 0.96 * pow(1.0 - max(dot(wn, -rd), 0.0), 4.0);
            float3 deepWater = mix(float3(0.01, 0.05, 0.11), float3(0.02, 0.14, 0.24), smoothstep(0.05, 0.42, sunElev));
            float3 waterCol = mix(deepWater, reflCol, clamp(fresnel, 0.0, 1.0));

            float2 sq = hitPos.xz;
            float2 sw = sq + 0.65 * float2(sin(sq.y * 0.42 + 0.7), cos(sq.x * 0.38 - 0.5));
            float senv = exp(-dot(sq - float2(-0.6, -0.4), sq - float2(-0.6, -0.4)) * 0.095)
                       + 0.75 * exp(-dot(sq - float2(2.6, 1.3), sq - float2(2.6, 1.3)) * 0.14)
                       + 0.55 * exp(-dot(sq - float2(-3.1, 2.1), sq - float2(-3.1, 2.1)) * 0.18);
            float sn1 = 1.0 - abs(sin(sw.x * 0.62) * cos(sw.y * 0.58));
            float bedH = sn1 * sn1 * 1.18 * peakScale * senv - 0.26;
            float foam = smoothstep(-0.18, 0.0, bedH) * (0.55 + 0.45 * sin(length(sq) * 10.0 - t * 3.2));
            float3 foamTint = mix(float3(0.28, 0.92, 1.0), float3(1.0, 0.95, 0.88), smoothstep(0.06, 0.24, sunElev));
            waterCol += foamTint * foam * 0.42;

            float spec = pow(max(dot(reflect(-sunDir, wn), -rd), 0.0), 110.0);
            waterCol += sunCol * spec * 3.4;

            float fog = 1.0 - exp(-dist * dist * 0.0018);
            col = mix(waterCol, mix(skyHorizon, skyMid, 0.25), clamp(fog, 0.0, 1.0));
        }

        col = (col * (2.51 * col + 0.03)) / (col * (2.43 * col + 0.59) + 0.14);
        col = pow(clamp(col, 0.0, 1.0), float3(1.0 / 2.2));
        return float4(col, 1.0);
        \"\"\"

        private let sanctuaryMSL = \"\"\"
        float2 p = float2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
        p.x *= size.x / max(size.y, 1.0);

        float t = time * (0.45 + p0 * 1.1);
        float yaw = (touchUV.x - 0.5) * 6.28318 + p5 * t * 0.24 + 0.42;
        float pitch = clamp((0.5 - touchUV.y) * 0.88 + 0.12, -0.2, 0.82);
        float camDist = mix(5.05, 3.25, p3);

        float3 ro = float3(
            cos(pitch) * sin(yaw) * camDist,
            max(sin(pitch) * camDist + 0.2, -0.78),
            cos(pitch) * cos(yaw) * camDist
        );
        float3 target = float3(0.0, 0.28, 0.0);
        float3 forward = normalize(target - ro);
        float3 right = normalize(cross(forward, float3(0.0, 1.0, 0.0)));
        float3 up = cross(right, forward);
        float3 rd = normalize(forward * 1.65 + right * p.x + up * p.y);

        float morph = p1;
        float bloomGain = 0.65 + p2 * 1.45;
        float hueShift = p4 * 6.28318;
        float3 accentA = mix(float3(1.0, 0.58, 0.16), 0.55 + 0.45 * cos(hueShift + float3(0.0, 2.0, 4.0)), 0.5 - 0.5 * cos(hueShift));
        float3 accentB = mix(float3(0.16, 0.86, 1.0), 0.55 + 0.45 * cos(hueShift + 3.14 + float3(0.0, 2.0, 4.0)), 0.5 - 0.5 * cos(hueShift));

        float cA = cos(t * 0.7);
        float sA = sin(t * 0.7);
        float cB = cos(t * 0.5);
        float sB = sin(t * 0.5);
        float3 relicCenter = float3(0.0, 0.38 + sin(t * 1.2) * 0.14, 0.0);

        float dist = 0.0;
        float hitMat = 0.0;
        float3 hitPos = ro;
        float glow = 0.0;

        for (int i = 0; i < 72; i++) {
            float3 pos = ro + rd * dist;
            float dFloor = pos.y + 1.2;

            float3 q = pos - relicCenter;
            float3 q1 = float3(cA * q.x - sA * q.z, q.y, sA * q.x + cA * q.z);
            float3 q2 = float3(q1.x, cB * q1.y - sB * q1.z, sB * q1.y + cB * q1.z);
            float dOct = (abs(q2.x) + abs(q2.y) + abs(q2.z) - (0.95 + morph * 0.22)) * 0.57735;
            float dBox = length(max(abs(q2) - float3(0.56), 0.0)) + min(max(abs(q2.x) - 0.56, max(abs(q2.y) - 0.56, abs(q2.z) - 0.56)), 0.0);
            float dCore = mix(dOct, max(dOct, dBox), morph * 0.7);

            float3 rq = float3(q1.x, q1.y * cB + q1.z * sB, -q1.y * sB + q1.z * cB);
            float dRing1 = length(float2(length(rq.xz) - 1.38, rq.y)) - 0.048;
            float dRing2 = length(float2(length(q2.xy) - 1.65, q2.z)) - 0.038;
            float dRings = min(dRing1, dRing2);

            float pAngle = atan2(pos.z, pos.x);
            float sector = 6.2831853 / 8.0;
            float snapped = floor(pAngle / sector + 0.5) * sector;
            float3 colPos = float3(cos(snapped) * 6.0, pos.y, sin(snapped) * 6.0);
            float2 colDelta = pos.xz - colPos.xz;
            float flute = cos(atan2(colDelta.y, colDelta.x) * 10.0) * 0.028;
            float dCol = length(colDelta) - (0.48 + flute);
            float dColBase = max(length(colDelta) - 0.68, abs(pos.y + 1.05) - 0.16);
            float dPillar = min(dCol, dColBase);

            float dPedestal = max(length(pos.xz) - 1.48, abs(pos.y + 1.08) - 0.12);
            float dStep = max(length(pos.xz) - 1.92, abs(pos.y + 1.15) - 0.05);
            float dArch = min(dPillar, min(dPedestal, dStep));

            float d = min(min(dFloor, dArch), min(dCore, dRings));
            glow += exp(-max(dCore, 0.0) * 5.8) * 0.022 + exp(-max(dRings, 0.0) * 10.0) * 0.018;

            if (d < 0.0028 * (1.0 + dist * 0.1)) {
                hitPos = pos;
                if (d == dCore) {
                    hitMat = 3.0;
                } else if (d == dRings) {
                    hitMat = 4.0;
                } else if (d == dFloor) {
                    hitMat = 1.0;
                } else {
                    hitMat = 2.0;
                }
                break;
            }
            dist += max(d * 0.82, 0.006);
            if (dist > 26.0) {
                break;
            }
        }

        float3 dpx = dfdx(hitPos);
        float3 dpy = dfdy(hitPos);
        float3 surfN = normalize(cross(dpx, dpy) + float3(1e-6, 1e-6, 1e-6));
        if (dot(surfN, rd) > 0.0) {
            surfN = -surfN;
        }
        if (hitMat > 0.5 && hitMat < 1.5) {
            float rip = sin(length(hitPos.xz) * 7.5 - t * 2.2) * 0.008;
            surfN = normalize(float3(hitPos.x * rip, 1.0, hitPos.z * rip));
        } else if (hitMat > 1.5 && hitMat < 2.5) {
            float pA = atan2(hitPos.z, hitPos.x);
            float pSec = 6.2831853 / 8.0;
            float pSnap = floor(pA / pSec + 0.5) * pSec;
            float2 cD = hitPos.xz - float2(cos(pSnap) * 6.0, sin(pSnap) * 6.0);
            if (length(hitPos.xz) > 2.4 && hitPos.y > -0.88) {
                float ca = atan2(cD.y, cD.x);
                float2 rad = normalize(cD + float2(1e-5));
                float2 tanv = float2(-rad.y, rad.x);
                float slopeF = sin(ca * 10.0) * 0.35;
                surfN = normalize(float3(rad.x + tanv.x * slopeF, 0.0, rad.y + tanv.y * slopeF));
            }
        }

        float3 fogCol = mix(float3(0.012, 0.016, 0.032), accentB * 0.06 + accentA * 0.03, clamp(0.45 - rd.y * 0.4, 0.0, 1.0));
        float3 col = fogCol;

        if (hitMat > 0.5) {
            float3 lightDir = normalize(relicCenter - hitPos);
            float lightDist = length(relicCenter - hitPos);
            float atten = 1.0 / (1.0 + lightDist * lightDist * 0.12);

            float sh = 1.0;
            float st = 0.08;
            for (int s = 0; s < 24; s++) {
                float3 sp = hitPos + surfN * 0.03 + lightDir * st;
                float sAng = atan2(sp.z, sp.x);
                float sSec = 6.2831853 / 8.0;
                float sSnap = floor(sAng / sSec + 0.5) * sSec;
                float sd = length(sp.xz - float2(cos(sSnap) * 6.0, sin(sSnap) * 6.0)) - 0.48;
                sh = min(sh, clamp(8.0 * sd / st, 0.0, 1.0));
                st += max(sd * 0.7, 0.12);
                if (st > lightDist - 0.9 || sh < 0.05) {
                    break;
                }
            }

            float diff = max(dot(surfN, lightDir), 0.0) * sh * atten;
            float topFill = max(surfN.y, 0.0) * 0.25;
            float fresnel = pow(1.0 - max(dot(surfN, -rd), 0.0), 3.4);

            if (hitMat > 2.5 && hitMat < 3.5) {
                float3 keyDir = normalize(float3(0.55, 0.9, 0.45));
                float spec = pow(max(dot(reflect(-keyDir, surfN), -rd), 0.0), 54.0);
                float3 coreDark = float3(0.05, 0.04, 0.08);
                col = mix(coreDark, accentA, 0.28 + 0.72 * max(dot(surfN, keyDir), 0.0))
                    + accentB * fresnel * 1.65
                    + float3(1.0, 0.97, 0.92) * spec * 1.6;
            } else if (hitMat > 3.5) {
                col = accentB * 1.8 + float3(1.0, 0.96, 0.92) * fresnel * 1.25;
            } else if (hitMat > 1.5) {
                float3 marble = float3(0.075, 0.082, 0.105);
                float rimSpec = pow(max(dot(reflect(-lightDir, surfN), -rd), 0.0), 28.0) * sh * atten;
                col = marble * (0.22 + topFill) + accentA * diff * 1.85 + accentB * rimSpec * 1.15;
            } else {
                float3 reflDir = reflect(rd, surfN);
                float3 reflCol = fogCol;
                float rt = 0.08;
                for (int b = 0; b < 36; b++) {
                    float3 bp = hitPos + surfN * 0.02 + reflDir * rt;
                    float3 bq = bp - relicCenter;
                    float3 bq1 = float3(cA * bq.x - sA * bq.z, bq.y, sA * bq.x + cA * bq.z);
                    float3 bq2 = float3(bq1.x, cB * bq1.y - sB * bq1.z, sB * bq1.y + cB * bq1.z);
                    float bOct = (abs(bq2.x) + abs(bq2.y) + abs(bq2.z) - (0.95 + morph * 0.22)) * 0.57735;
                    float3 brq = float3(bq1.x, bq1.y * cB + bq1.z * sB, -bq1.y * sB + bq1.z * cB);
                    float bRing = min(length(float2(length(brq.xz) - 1.38, brq.y)) - 0.055, length(float2(length(bq2.xy) - 1.65, bq2.z)) - 0.048);
                    float bAng = atan2(bp.z, bp.x);
                    float bSec = 6.2831853 / 8.0;
                    float bSnap = floor(bAng / bSec + 0.5) * bSec;
                    float bPil = length(bp.xz - float2(cos(bSnap) * 6.0, sin(bSnap) * 6.0)) - 0.48;
                    float bd = min(min(bOct, bRing), bPil);
                    if (bd < 0.025) {
                        if (bd == bOct) {
                            reflCol = accentA * 1.45;
                        } else if (bd == bRing) {
                            reflCol = accentB * 1.85;
                        } else {
                            reflCol = float3(0.05, 0.06, 0.09) + accentA * 0.42 / (1.0 + rt * 0.18);
                        }
                        break;
                    }
                    rt += max(bd * 0.85, 0.06);
                    if (rt > 16.0) {
                        break;
                    }
                }
                float ringPulse = smoothstep(0.94, 1.0, sin(length(hitPos.xz) * 4.5 - t * 2.2)) * exp(-length(hitPos.xz) * 0.22);
                float3 obsidian = float3(0.022, 0.026, 0.038) + accentA * diff * 0.72;
                col = mix(obsidian, reflCol, 0.34 + fresnel * 0.62) + accentB * ringPulse * 1.4;
            }

            float fog = 1.0 - exp(-dist * dist * 0.0075);
            col = mix(col, fogCol, clamp(fog, 0.0, 1.0));
        }

        col += mix(accentA, accentB, 0.45) * glow * bloomGain * 0.72;
        col = (col * (2.51 * col + 0.03)) / (col * (2.43 * col + 0.59) + 0.14);
        col = pow(clamp(col, 0.0, 1.0), float3(1.0 / 2.2));
        return float4(col, 1.0);
        \"\"\"

        struct ContentView: View {
            let timer = Timer.publish(every: 0.033, on: .main, in: .common).autoconnect()
            @State private var world = 0
            @State private var elapsed = 0.0
            @State private var isPlaying = true
            @State private var autoOrbit = true
            @State private var orbitPoint = CGPoint(x: \(viewW / 2), y: \(viewH / 2))
            @State private var speed = 0.65
            @State private var primaryParam = 0.55
            @State private var secondaryParam = 0.52
            @State private var zoom = 0.42
            @State private var palette = 0.08
            @State private var copied = false

            private var activeFragment: String {
                if world == 0 { return gargantuaMSL }
                if world == 1 { return mandelbulbMSL }
                if world == 2 { return archipelagoMSL }
                return sanctuaryMSL
            }

            private var worldTitle: String {
                if world == 0 { return "Gargantua Black Hole" }
                if world == 1 { return "3D Mandelbulb Sovereign" }
                if world == 2 { return "Solstice Archipelago" }
                return "Obsidian Sanctuary"
            }

            private var worldTechnique: String {
                if world == 0 { return "112-step Schwarzschild geodesic lensing + Doppler disk" }
                if world == 1 { return "42x6 3D Mandelbulb DE + orbit traps + Fresnel corona" }
                if world == 2 { return "120-step domain-warped fBM + soft shadows + 32-step ocean reflection" }
                return "72-step radial colonnade + soft shadows + 36-step mirror floor"
            }

            private var p1Label: String {
                if world == 0 { return "Disk Glow" }
                if world == 1 { return "Power (6-10)" }
                if world == 2 { return "Peak Height" }
                return "Relic Morph"
            }

            private var p2Label: String {
                if world == 0 { return "Gravity" }
                if world == 1 { return "Corona Glow" }
                if world == 2 { return "Sun Altitude" }
                return "Light Bloom"
            }

            private var p4Label: String {
                if world == 0 { return "Spectrum" }
                if world == 1 { return "Iridescence" }
                if world == 2 { return "Twilight" }
                return "Accent Hue"
            }

            private var yawDegrees: Int {
                Int(((orbitPoint.x / \(viewW).0) - 0.5) * 360.0)
            }

            private var pitchDegrees: Int {
                Int((0.5 - (orbitPoint.y / \(viewH).0)) * 90.0)
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("3D Metal Worlds")
                                    .font(.title3)
                                    .bold()
                                Text("Drag viewport to orbit 3D camera • ACES filmic tone mapping")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                autoOrbit.toggle()
                            } label: {
                                Image(systemName: autoOrbit ? "globe" : "hand.draw.fill")
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            Button {
                                isPlaying.toggle()
                            } label: {
                                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }

                        Picker("World", selection: $world) {
                            Text("Black Hole").tag(0)
                            Text("Mandelbulb").tag(1)
                            Text("Archipelago").tag(2)
                            Text("Sanctuary").tag(3)
                        }
                        .pickerStyle(.segmented)

                        ZStack(alignment: .topLeading) {
                            MetalShaderView(
                                fragment: activeFragment,
                                time: elapsed,
                                touch: orbitPoint,
                                parameters: [speed, primaryParam, secondaryParam, zoom, palette, autoOrbit ? 1.0 : 0.0]
                            )
                            .frame(width: \(viewW), height: \(viewH))
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18)
                                    .stroke(.white.opacity(0.22), lineWidth: 1)
                            )
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        let x = min(max(value.location.x, 0), \(viewW).0)
                                        let y = min(max(value.location.y, 0), \(viewH).0)
                                        orbitPoint = CGPoint(x: x, y: y)
                                        autoOrbit = false
                                    }
                            )

                            HStack(spacing: 6) {
                                Text("YAW \\(yawDegrees)° • PITCH \\(pitchDegrees)°")
                                    .font(.caption2)
                                    .monospaced()
                                    .bold()
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(.black.opacity(0.55), in: Capsule())

                                if !autoOrbit {
                                    Button("Reset Orbit") {
                                        orbitPoint = CGPoint(x: \(viewW / 2), y: \(viewH / 2))
                                        autoOrbit = true
                                    }
                                    .font(.caption2)
                                    .buttonStyle(.bordered)
                                    .controlSize(.mini)
                                    .tint(.white)
                                }
                            }
                            .padding(10)
                        }
                        .frame(maxWidth: .infinity)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Label(worldTitle, systemImage: "cube.transparent.fill")
                                    .font(.caption)
                                    .bold()
                                    .foregroundStyle(.purple)
                                Spacer()
                                Text("t=\\(elapsed.formatted(.number.precision(.fractionLength(1))))s")
                                    .font(.caption2)
                                    .monospaced()
                                    .foregroundStyle(.secondary)
                            }
                            Text(worldTechnique)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        VStack(spacing: 8) {
                            HStack {
                                Text("Motion").frame(width: 94, alignment: .leading)
                                Slider(value: $speed, in: 0.0...1.5)
                            }
                            HStack {
                                Text(p1Label).frame(width: 94, alignment: .leading)
                                Slider(value: $primaryParam, in: 0.0...1.0)
                            }
                            HStack {
                                Text(p2Label).frame(width: 94, alignment: .leading)
                                Slider(value: $secondaryParam, in: 0.0...1.0)
                            }
                            HStack {
                                Text("Camera Zoom").frame(width: 94, alignment: .leading)
                                Slider(value: $zoom, in: 0.0...1.0)
                            }
                            HStack {
                                Text(p4Label).frame(width: 94, alignment: .leading)
                                Slider(value: $palette, in: 0.0...1.0)
                            }
                        }
                        .font(.caption)
                        .padding(12)
                        .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))

                        HStack {
                            Button(copied ? "Copied MSL!" : "Copy 3D MSL") {
                                Task {
                                    do {
                                        try await Host.copy(activeFragment)
                                        copied = true
                                    } catch {
                                        copied = false
                                    }
                                }
                            }
                            .buttonStyle(.bordered)
                            Spacer()
                            Button("Remix 3D World") {
                                Task {
                                    try? await Host.sendPrompt("Remix \\(worldTitle) into a new real-time 3D MetalShaderView world with dramatic lighting and orbital camera controls.")
                                }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(16)
                }
                .onChange(of: world) { _, _ in
                    copied = false
                }
                .onReceive(timer) { _ in
                    if isPlaying {
                        elapsed += 0.033
                    }
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "challenge-metal-3d-worlds",
            title: "3D Metal Worlds",
            subtitle: "Black hole lensing, 3D Mandelbulb, alpine ocean & mirror sanctuary",
            symbol: "cube.transparent.fill",
            section: .engineChallenges,
            badges: ["3D Raymarch", "Relativity", "Reflections", "ACES Filmic"],
            macOSFitNote: "Four full-3D GPU raymarched worlds compiled live on Apple Silicon via MetalShaderView: Schwarzschild black hole lensing, 3D Mandelbulb fractal, reflective sunset archipelago, and a mirror-floored brutalist sanctuary. Drag to orbit the 3D camera!",
            preferredStyle: .window,
            chatPrompt: "Create an interactive 3D Metal GPU showcase with a ray-bent black hole, a 3D Mandelbulb fractal, a sunset mountain archipelago with reflective ocean, and a mirror-floored obsidian sanctuary.",
            files: [SourceFile(name: "Metal3DWorlds.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }
}
