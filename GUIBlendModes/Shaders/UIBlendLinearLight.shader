Shader "UI/BlendModes/LinearLight"
{
    Properties
    {
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Color) = (1, 1, 1, 1)
        _StencilComp ("Stencil Comparison", Float) = 8
        _Stencil ("Stencil ID", Float) = 0
        _StencilOp ("Stencil Operation", Float) = 0
        _StencilWriteMask ("Stencil Write Mask", Float) = 255
        _StencilReadMask ("Stencil Read Mask", Float) = 255
        _ColorMask ("Color Mask", Float) = 15
    }

    SubShader
    {
        Tags
        {
            "IGNOREPROJECTOR" = "true"
            "PreviewType" = "Plane"
            "QUEUE" = "Transparent"
            "RenderType" = "Transparent"
        }

        LOD 950
        Cull Off
        ZWrite Off
        ZClip On
        ZTest [unity_GUIZTestMode]
        Blend SrcAlpha OneMinusSrcAlpha
        ColorMask [_ColorMask]

        Stencil
        {
            Ref [_Stencil]
            Comp [_StencilComp]
            Pass [_StencilOp]
            ReadMask [_StencilReadMask]
            WriteMask [_StencilWriteMask]
        }

        GrabPass { }

        Pass
        {
            Name "LINEARLIGHT"

            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma shader_feature DITHERING_NOISE

            #include "UnityCG.cginc"

            sampler2D _MainTex;
            sampler2D _GrabTexture;
            float4 _Color;
            float4 _TextureSampleAdd;

            struct appdata
            {
                float4 vertex : POSITION;
                float4 color : COLOR;
                float2 texcoord : TEXCOORD0;
            };

            struct v2f
            {
                float4 position : SV_POSITION;
                float4 color : COLOR;
                float2 texcoord : TEXCOORD0;
                float4 grabPos : TEXCOORD1;
            };

            v2f vert(appdata v)
            {
                v2f o;
                o.position = UnityObjectToClipPos(v.vertex);
                o.grabPos = ComputeGrabScreenPos(o.position);
                o.color = v.color * _Color;
                o.texcoord = v.texcoord;
                return o;
            }

            float4 frag(v2f i) : SV_Target
            {
                float4 src = (tex2D(_MainTex, i.texcoord) + _TextureSampleAdd) * i.color;
                clip(src.a - 0.01);

                float3 dst = tex2D(_GrabTexture, i.grabPos.xy / i.grabPos.w).rgb;
                float3 rgb = dst + 2.0 * src.rgb - 1.0;

                #if defined(DITHERING_NOISE)
                    float noise = frac(dot(i.position.xy, float2(0.06711056, 0.00583715)));
                    noise = frac(noise * 52.98292);
                    rgb += noise * (1.0 / 255.0) - (0.5 / 255.0);
                #endif

                return float4(rgb, src.a);
            }
            ENDCG
        }
    }
}
