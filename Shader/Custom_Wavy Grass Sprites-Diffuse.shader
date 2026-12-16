Shader "Custom/Wavy Grass Sprites-Diffuse" {
    Properties {
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Color) = (1,1,1,1)
        [HideInInspector] _RendererColor ("RendererColor", Color) = (1,1,1,1)
        [HideInInspector] _Flip ("Flip", Vector) = (1,1,1,1)
        [PerRendererData] _AlphaTex ("External Alpha", 2D) = "white" {}
        [PerRendererData] _EnableExternalAlpha ("Enable External Alpha", Float) = 0
        _WaveSpeed ("Wave Speed", Float) = 1
        _WaveMagnitude ("Wave Magnitude", Float) = 1
        _WaveFrequency ("Wave Frequency", Float) = 1
        _WorldOffset ("World Offset", Float) = 1
        _ClampZ ("Clamp Z Position", Float) = 1
        _HeightOffset ("Height Offset", Float) = 0
        [PerRendererData] _PushAmount ("Push Amount (Player)", Float) = 0
    }
    SubShader {
        Tags {
            "CanUseSpriteAtlas"="true"
            "DisableBatching"="true"
            "IGNOREPROJECTOR"="true"
            "PreviewType"="Plane"
            "QUEUE"="Transparent"
            "RenderType"="Transparent"
        }
        Cull Off
        ZWrite Off
        ZClip On
        Blend One OneMinusSrcAlpha, One OneMinusSrcAlpha

        Pass {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile _ ETC1_EXTERNAL_ALPHA
            #pragma target 3.0
            #include "UnityCG.cginc"

            struct appdata_t {
                float4 vertex : POSITION;
                float4 color : COLOR;
                float2 texcoord : TEXCOORD0;
            };

            struct v2f {
                float4 vertex : SV_POSITION;
                fixed4 color : COLOR;
                float2 texcoord : TEXCOORD0;
            };

            sampler2D _MainTex;
            sampler2D _AlphaTex;
            fixed4 _Color;
            fixed4 _RendererColor;
            float2 _Flip;
            float _EnableExternalAlpha;
            float _WaveSpeed;
            float _WaveMagnitude;
            float _WaveFrequency;
            float _WorldOffset;
            float _ClampZ;
            float _HeightOffset;
            float _PushAmount;

            v2f vert(appdata_t v) {
                v2f o;

                float worldX = unity_ObjectToWorld[0].w;
                float worldZ = unity_ObjectToWorld[2].w;

                float phase = (worldZ + worldX) * _WorldOffset * _WaveFrequency + _Time.y * _WaveSpeed;
                float wave = sin(phase) * _WaveMagnitude;
                wave = wave * 1.25 + _PushAmount;

                float row1 = unity_ObjectToWorld[1].x + unity_ObjectToWorld[1].y + unity_ObjectToWorld[1].z;
                float height = _HeightOffset * row1 + v.vertex.y;
                float disp = height * wave;

                float clampZ = clamp(worldZ, -_ClampZ, _ClampZ);
                float scale = abs(clampZ) + 1.0;

                float3 localPos;
                localPos.x = disp * scale + v.vertex.x;
                localPos.y = v.vertex.y;
                localPos.z = v.vertex.z;
                localPos.xy *= _Flip.xy;

                o.vertex = mul(UNITY_MATRIX_VP, mul(unity_ObjectToWorld, float4(localPos, 1.0)));
                o.color = v.color * _Color * _RendererColor;
                o.texcoord = v.texcoord;
                return o;
            }

            fixed4 frag(v2f i) : SV_Target {
                float4 tex = tex2D(_MainTex, i.texcoord);
                #ifdef ETC1_EXTERNAL_ALPHA
                    float alphaTex = tex2D(_AlphaTex, i.texcoord).r;
                    tex.a = _EnableExternalAlpha * (alphaTex - tex.a) + tex.a;
                #endif

                float3 rgb = i.color.rgb * UNITY_LIGHTMODEL_AMBIENT.rgb * 2.0 * tex.rgb;
                float alpha = i.color.a * tex.a;
                return float4(alpha * rgb, alpha);
            }
            ENDCG
        }
    }
    Fallback "Transparent/VertexLit"
}
