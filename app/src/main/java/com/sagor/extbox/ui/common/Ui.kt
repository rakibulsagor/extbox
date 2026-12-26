package com.sagor.extbox.ui.common

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import com.sagor.extbox.ui.theme.LocalBenchPalette

@Composable
fun AppTextField(
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    label: String? = null,
    placeholder: String? = null,
    leadingIcon: (@Composable () -> Unit)? = null,
    trailingIcon: (@Composable () -> Unit)? = null,
    prefix: String? = null,
    supportingText: String? = null,
    enabled: Boolean = true,
    isError: Boolean = false,
    singleLine: Boolean = true,
) {
    val palette = LocalBenchPalette.current
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        modifier = modifier,
        enabled = enabled,
        singleLine = singleLine,
        isError = isError,
        shape = MaterialTheme.shapes.extraSmall,
        textStyle = MaterialTheme.typography.bodyLarge,
        label = label?.let { { Text(it) } },
        placeholder = placeholder?.let { { Text(it, color = palette.inkMuted) } },
        leadingIcon = leadingIcon,
        trailingIcon = trailingIcon,
        prefix = prefix?.let { { Text(it) } },
        supportingText = supportingText?.let { { Text(it) } },
        colors = OutlinedTextFieldDefaults.colors(
            focusedTextColor = palette.ink,
            unfocusedTextColor = palette.ink,
            disabledTextColor = palette.ink2,
            focusedBorderColor = palette.ring,
            unfocusedBorderColor = palette.lineStrong,
            disabledBorderColor = palette.line,
            errorBorderColor = palette.danger,
            focusedLabelColor = palette.ring,
            unfocusedLabelColor = palette.ink2,
            disabledLabelColor = palette.inkMuted,
            errorLabelColor = palette.danger,
            focusedPrefixColor = palette.ink2,
            unfocusedPrefixColor = palette.ink2,
            cursorColor = palette.ring,
            focusedSupportingTextColor = palette.inkMuted,
            unfocusedSupportingTextColor = palette.inkMuted,
            errorSupportingTextColor = palette.danger,
            focusedContainerColor = palette.surface,
            unfocusedContainerColor = palette.surface,
            disabledContainerColor = palette.surface2,
            errorContainerColor = palette.surface,
        ),
    )
}

@Composable
fun LocalPill(modifier: Modifier = Modifier) {
    val palette = LocalBenchPalette.current
    Row(
        modifier = modifier
            .clip(RoundedCornerShape(999.dp))
            .background(palette.statusLocalBg)
            .padding(horizontal = 8.dp, vertical = 3.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            modifier = Modifier
                .size(6.dp)
                .clip(CircleShape)
                .background(palette.statusLocalText),
        )
        Spacer(Modifier.width(5.dp))
        Text(
            text = "Local",
            style = MaterialTheme.typography.labelSmall,
            color = palette.statusLocalText,
        )
    }
}
