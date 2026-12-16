Shader "Custom/Sway Coral Sprites-Diffuse" {
    Properties {
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Color) = (1,1,1,1)
        [MaterialToggle] PixelSnap ("Pixel snap", Float) = 0
        [HideInInspector] _RendererColor ("RendererColor", Color) = (1,1,1,1)
        [HideInInspector] _Flip ("Flip", Vector) = (1,1,1,1)
        [PerRendererData] _AlphaTex ("External Alpha", 2D) = "white" {}
        [PerRendererData] _EnableExternalAlpha ("Enable External Alpha", Float) = 0
        _SwaySpeed ("SwaySpeed", Float) = 1
        _SwayAmount ("Sway Amount", Float) = 1
        _WorldOffset ("World Offset", Float) = 1
        _HeightOffset ("Height Offset", Float) = 0
        [Toggle(FRAMERATE_SNAPPING)] _EnableFramerateSnapping ("Enable Framerate Snapping", Float) = 0
        _SnappedFramerate ("Snapped Framerate", Float) = 12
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
            #pragma multi_compile _ PIXELSNAP_ON
            #pragma multi_compile _ ETC1_EXTERNAL_ALPHA
            #pragma shader_feature FRAMERATE_SNAPPING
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
            float _SwaySpeed;
            float _SwayAmount;
            float _WorldOffset;
            float _HeightOffset;
            float _SnappedFramerate;

            v2f vert(appdata_t v) {
                v2f o;

                float t = _Time.y;
                #ifdef FRAMERATE_SNAPPING
                    t = floor(_Time.y * _SnappedFramerate) / _SnappedFramerate;
                #endif

                float phase = (unity_ObjectToWorld[0].w + unity_ObjectToWorld[1].w) * _WorldOffset;
                phase = t * _SwaySpeed + phase;
                float sway = sin(phase) * _SwayAmount;

                float height = v.vertex.y + _HeightOffset;
                float3 localPos;
                localPos.x = height * sway * 1.25 + v.vertex.x;
                localPos.y = v.vertex.y;
                localPos.z = v.vertex.z;
                localPos.xy *= _Flip.xy;

                float4 clipPos = mul(UNITY_MATRIX_VP, mul(unity_ObjectToWorld, float4(localPos, 1.0)));

                #ifdef PIXELSNAP_ON
                    clipPos.xy = clipPos.xy / clipPos.w;
                    float2 grid = _ScreenParams.xy * 0.5;
                    clipPos.xy = round(clipPos.xy * grid) / grid;
                    clipPos.xy = clipPos.w * clipPos.xy;
                #endif

                o.vertex = clipPos;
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
